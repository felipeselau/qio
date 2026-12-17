import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:cloud_firestore/cloud_firestore.dart' hide Query, Transaction;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/alerts_config.dart';
import '../models/expiry_config.dart';
import '../models/queue_goals.dart';
import '../models/history_entry.dart';
import '../models/queue.dart';
import '../models/queue_info.dart';
import '../models/queue_entry.dart';
import '../models/queue_feedback.dart';
import '../models/queue_schedule.dart';
import '../models/queue_slot.dart';
import 'history_privacy.dart';
import 'action_errors.dart';
import 'analytics_service.dart';
import 'claim_entry.dart';
import 'delete_service.dart';
import 'finish_entry.dart';
import 'group_service.dart' show GroupBatchResult, chunkList, groupBatchLimit;
import 'join_url.dart';
import 'mirror.dart';
import 'resilient_stream.dart';
import 'slug.dart';
import 'waiting_count.dart';

const maxQueuesPerOwner = 20;

bool isQueueLimitReached(int count) => count >= maxQueuesPerOwner;

class QueueLimitReached implements Exception {
  const QueueLimitReached();
}

class SlugTaken implements Exception {
  const SlugTaken();
}

typedef GroupStatusResult = GroupBatchResult;

class QueueService {
  QueueService._()
    : _firestore = FirebaseFirestore.instance,
      _rtdb = FirebaseDatabase.instance,
      _auth = FirebaseAuth.instance;

  @visibleForTesting
  QueueService.forTesting(this._firestore, this._rtdb, this._auth);

  static final QueueService instance = QueueService._();

  final FirebaseFirestore _firestore;
  final FirebaseDatabase _rtdb;
  final FirebaseAuth _auth;
  final Map<String, bool> _anonymizeKnown = {};

  @visibleForTesting
  DeleteService? deleteService;

  String get _uid => _auth.currentUser?.uid ?? '';

  String get currentUid => _uid;

  Stream<List<Queue>> watchOwnerQueues() {
    return _firestore
        .collection('queues')
        .where('ownerId', isEqualTo: _uid)
        .snapshots()
        .map(
          (snap) => snap.docs
              .where((d) => d.data()['deleting'] != true)
              .map((d) => Queue.fromDoc(d.id, d.data()))
              .toList(),
        );
  }

  Future<bool> isAtQueueLimit(String ownerId) async {
    final owned = await _firestore
        .collection('queues')
        .where('ownerId', isEqualTo: ownerId)
        .count()
        .get();
    return isQueueLimitReached(owned.count ?? 0);
  }

  Future<void> ensureUnderQueueLimit(String ownerId) async {
    if (await isAtQueueLimit(ownerId)) throw const QueueLimitReached();
  }

  Future<Queue> createQueue({
    required String name,
    String? description,
    int? avgServiceMin,
    int maxWaiting = 0,
    String? groupId,
    QueueMode mode = QueueMode.queue,
    List<QueueSlot> slots = const [],
    QueueSchedule? schedule,
    String? brandColor,
    AlertsConfig? alerts,
    ExpiryConfig? expiry,
    QueueGoals? goals,
  }) async {
    await ensureUnderQueueLimit(_uid);
    final info = QueueInfo(
      name: name,
      description: description,
      avgServiceMin: avgServiceMin ?? defaultAvgServiceMin,
    );
    final infoError = info.error;
    if (infoError != null) throw FormatException(infoError.name);
    final normalized = info.normalized();
    name = normalized.name;
    description = normalized.description;
    final avg = normalized.avgServiceMin;
    final now = DateTime.now();
    final docRef = await _firestore.collection('queues').add({
      'ownerId': _uid,
      'name': name,
      'description': description,
      'status': QueueStatus.open.value,
      'avgServiceMin': avg,
      'maxWaiting': maxWaiting,
      'groupId': ?groupId,
      if (schedule != null && schedule.enabled) 'schedule': schedule.toMap(),
      'brandColor': ?brandColor,
      if (alerts != null) 'alerts': alerts.toMap(),
      if (expiry != null && expiry.enabled) 'expiry': expiry.toMap(),
      if (goals != null && goals.hasGoal) 'goals': goals.toMap(),
      if (mode == QueueMode.schedule) ...{
        'mode': mode.value,
        'slots': [for (final s in slots) s.toMap()],
      },
      'createdAt': Timestamp.fromDate(now),
    });

    final queueId = docRef.id;
    // Escrita inicial mantida de propósito: o dono usa a fila na hora (QR,
    // rules de entries dependem de owners/{id}/ownerUid e a web precisa de
    // meta) e o trigger mirrorQueueToRtdb leva segundos. O trigger confirma.
    try {
      await _rtdb.ref('owners/$queueId').set({'ownerUid': _uid});
      await _rtdb.ref('queues/$queueId/meta').set({
        'nextTicket': 0,
        'serving': 0,
        'status': QueueStatus.open.value,
        'name': name,
        'description': description,
        'avgServiceMin': avg,
        'maxWaiting': maxWaiting,
        'brandColor': ?brandColor,
        if (mode == QueueMode.schedule) ...{
          'mode': mode.value,
          'slots': slotsMirror(slots),
        },
        'updatedAt': ServerValue.timestamp,
      });
    } catch (_) {
      try {
        await docRef.delete();
      } catch (_) {}
      rethrow;
    }

    unawaited(AnalyticsController.instance.service.queueCreated(queueId));
    return Queue(
      id: queueId,
      ownerId: _uid,
      name: name,
      description: description,
      status: QueueStatus.open,
      avgServiceMin: avg,
      createdAt: now,
      groupId: groupId,
      maxWaiting: maxWaiting,
      schedule: schedule,
      brandColor: brandColor,
      alerts: alerts,
      expiry: expiry != null && expiry.enabled ? expiry : null,
      goals: goals != null && goals.hasGoal ? goals : null,
      mode: mode,
      slots: slots,
    );
  }

  // Reparo de posse para escritas de entries/serving (que o app ainda faz no
  // RTDB); os setters de fila não chamam mais, quem espelha é o trigger.
  Future<void> _ensureOwnerMirror(String queueId) async {
    final snap = await _rtdb.ref('owners/$queueId').get();
    final val = snap.value as Map<dynamic, dynamic>?;
    if (val == null || val['ownerUid'] != _uid) {
      await _rtdb.ref('owners/$queueId').set({'ownerUid': _uid});
    }
  }

  final Set<String> _mirrorChecked = {};

  Future<void> _ensureOwnerMirrorIfOwner(String queueId) async {
    final key = '$_uid/$queueId';
    if (_mirrorChecked.contains(key)) return;
    final doc = await _firestore.collection('queues').doc(queueId).get();
    if (doc.data()?['ownerId'] == _uid) {
      await _ensureOwnerMirror(queueId);
    }
    _mirrorChecked.add(key);
  }

  // Reparo (só escreve quando diverge) e rede de segurança para filas legadas
  // ou criadas antes do trigger; chamado ao abrir o painel.
  Future<void> ensureMirror(String queueId) async {
    final ownerSnap = await _rtdb.ref('owners/$queueId').get();
    final metaRef = _rtdb.ref('queues/$queueId/meta');
    final metaSnap = await metaRef.get();
    final owner = ownerSnap.value as Map<dynamic, dynamic>?;
    final meta = metaSnap.value as Map<dynamic, dynamic>?;

    final doc = await _firestore.collection('queues').doc(queueId).get();
    final data = doc.data();
    if (data == null || data['ownerId'] != _uid) return;
    final queue = Queue.fromDoc(queueId, data);

    if (mirrorNeedsRepair(owner, meta, _uid)) {
      await _rtdb.ref('owners/$queueId').set({'ownerUid': _uid});
    }
    final info = QueueInfo.forMirror(
      name: queue.name,
      description: queue.description,
      avgServiceMin: queue.avgServiceMin,
    );
    if (meta == null) {
      await metaRef.set({
        'nextTicket': 0,
        'serving': 0,
        'status': queue.status.value,
        'name': info.name,
        'description': info.description,
        'avgServiceMin': info.avgServiceMin,
        'maxWaiting': queue.maxWaiting,
        'brandColor': ?queue.brandColor,
        'logoUrl': ?queue.logoUrl,
        if (queue.status != QueueStatus.open) ...{
          'statusMessage': ?queue.statusMessage,
          if (queue.resumeAt != null)
            'resumeAt': queue.resumeAt!.millisecondsSinceEpoch,
        },
        if (queue.isScheduled) ...{
          'mode': queue.mode.value,
          'slots': slotsMirror(queue.slots),
        },
        'updatedAt': ServerValue.timestamp,
      });
    } else {
      final patch = {
        ...?mirrorModeSlotsPatch(meta, queue.mode, queue.slots),
        ...?mirrorInfoPatch(meta, info),
      };
      if (patch.isNotEmpty) {
        await metaRef.update({...patch, 'updatedAt': ServerValue.timestamp});
      }
    }
    _mirrorChecked.add('$_uid/$queueId');
  }

  Future<void> updateQueueStatus(
    String queueId,
    QueueStatus status, {
    String? message,
    DateTime? resumeAt,
  }) async {
    final keepNotice = status != QueueStatus.open;
    final text = keepNotice && message != null && message.trim().isNotEmpty
        ? message.trim()
        : null;
    final until = keepNotice ? resumeAt : null;
    await _firestore.collection('queues').doc(queueId).update({
      'status': status.value,
      'statusMessage': text ?? FieldValue.delete(),
      'resumeAt': until != null
          ? Timestamp.fromDate(until)
          : FieldValue.delete(),
    });
  }

  Future<GroupStatusResult> updateGroupStatus(
    String groupId,
    QueueStatus status, {
    String? message,
    DateTime? resumeAt,
  }) async {
    final keepNotice = status != QueueStatus.open;
    final text = keepNotice && message != null && message.trim().isNotEmpty
        ? message.trim()
        : null;
    final until = keepNotice ? resumeAt : null;
    final snap = await _firestore
        .collection('queues')
        .where('ownerId', isEqualTo: _uid)
        .where('groupId', isEqualTo: groupId)
        .get();
    final docs = snap.docs.where((d) => d.data()['deleting'] != true).toList();
    var updated = 0;
    for (final chunk in chunkList(docs, groupBatchLimit)) {
      final batch = _firestore.batch();
      for (final d in chunk) {
        batch.update(d.reference, {
          'status': status.value,
          'statusMessage': text ?? FieldValue.delete(),
          'resumeAt': until != null
              ? Timestamp.fromDate(until)
              : FieldValue.delete(),
        });
      }
      try {
        await batch.commit();
        updated += chunk.length;
      } on Exception {
        continue;
      }
    }
    return GroupStatusResult(total: docs.length, updated: updated);
  }

  Future<GroupStatusResult> applyGroupAlerts(
    String groupId,
    AlertsConfig config,
  ) async {
    if (config.validate() != null) {
      throw const FormatException('invalid alerts');
    }
    final snap = await _firestore
        .collection('queues')
        .where('ownerId', isEqualTo: _uid)
        .where('groupId', isEqualTo: groupId)
        .get();
    final docs = snap.docs.where((d) => d.data()['deleting'] != true).toList();
    var updated = 0;
    for (final chunk in chunkList(docs, groupBatchLimit)) {
      final batch = _firestore.batch();
      for (final d in chunk) {
        batch.update(d.reference, {'alerts': config.toMap()});
      }
      try {
        await batch.commit();
        updated += chunk.length;
      } on Exception {
        continue;
      }
    }
    return GroupStatusResult(total: docs.length, updated: updated);
  }

  Future<void> updateSchedule(String queueId, QueueSchedule? schedule) async {
    await _firestore.collection('queues').doc(queueId).update({
      'schedule': schedule != null && schedule.enabled
          ? schedule.toMap()
          : FieldValue.delete(),
      'scheduleLastDesired': FieldValue.delete(),
    });
  }

  Future<void> updateAlerts(String queueId, AlertsConfig config) async {
    await _firestore.collection('queues').doc(queueId).update({
      'alerts': config.toMap(),
    });
  }

  Future<void> updateBrandColor(String queueId, String? hex) async {
    await _firestore.collection('queues').doc(queueId).update({
      'brandColor': hex ?? FieldValue.delete(),
    });
  }

  Future<String> uploadLogo(String queueId, Uint8List bytes) async {
    if (bytes.lengthInBytes >= 300 * 1024) {
      throw const FormatException('logo too large');
    }
    final ref = FirebaseStorage.instance.ref('queue-logos/$queueId/logo.jpg');
    await ref.putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
    final url = await ref.getDownloadURL();
    await _firestore.collection('queues').doc(queueId).update({'logoUrl': url});
    return url;
  }

  Future<void> removeLogo(String queueId) async {
    try {
      await FirebaseStorage.instance
          .ref('queue-logos/$queueId/logo.jpg')
          .delete();
    } on FirebaseException catch (e) {
      if (e.code != 'object-not-found') rethrow;
    }
    await _firestore.collection('queues').doc(queueId).update({
      'logoUrl': FieldValue.delete(),
    });
  }

  Future<DocumentSnapshot<Map<String, dynamic>>?> _readSlug(String slug) async {
    try {
      return await _firestore.collection('queueSlugs').doc(slug).get();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  SlugAvailability _availabilityOf(
    DocumentSnapshot<Map<String, dynamic>>? snap,
  ) {
    if (snap == null) return SlugAvailability.taken;
    final data = snap.data();
    final releasedAt = data?['releasedAt'];
    return slugAvailability(
      exists: snap.exists,
      uid: _uid,
      now: DateTime.now(),
      released: data?['released'] == true,
      ownerId: data?['ownerId'] as String?,
      releasedAt: releasedAt is Timestamp ? releasedAt.toDate() : null,
    );
  }

  Future<void> setSlug(
    String queueId, {
    String? currentSlug,
    String? newSlug,
  }) async {
    if (newSlug == currentSlug) return;
    final slugs = _firestore.collection('queueSlugs');
    if (newSlug != null &&
        _availabilityOf(await _readSlug(newSlug)) == SlugAvailability.taken) {
      throw const SlugTaken();
    }
    var releaseCurrent = false;
    if (currentSlug != null) {
      final snap = await _readSlug(currentSlug);
      final data = snap?.data();
      releaseCurrent =
          snap != null &&
          canReleaseSlug(
            exists: snap.exists,
            uid: _uid,
            queueId: queueId,
            released: data?['released'] == true,
            ownerId: data?['ownerId'] as String?,
            docQueueId: data?['queueId'] as String?,
          );
    }
    final batch = _firestore.batch();
    if (newSlug != null) {
      batch.set(slugs.doc(newSlug), {
        'queueId': queueId,
        'ownerId': _uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    if (releaseCurrent) {
      batch.update(slugs.doc(currentSlug!), {
        'released': true,
        'releasedAt': FieldValue.serverTimestamp(),
      });
    }
    batch.update(_firestore.collection('queues').doc(queueId), {
      'slug': newSlug ?? FieldValue.delete(),
    });
    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' &&
          newSlug != null &&
          _availabilityOf(await _readSlug(newSlug)) == SlugAvailability.taken) {
        throw const SlugTaken();
      }
      rethrow;
    }
  }

  Future<void> updatePosterTitle(String queueId, String? title) async {
    await _firestore.collection('queues').doc(queueId).update({
      'posterTitle': title ?? FieldValue.delete(),
    });
  }

  Future<void> updateMaxWaiting(String queueId, int maxWaiting) async {
    await _firestore.collection('queues').doc(queueId).update({
      'maxWaiting': maxWaiting,
    });
  }

  Future<void> updateAnonymizePhone(String queueId, bool value) async {
    await _firestore.collection('queues').doc(queueId).update({
      'anonymizePhone': value,
    });
  }

  Future<void> updateExpiry(String queueId, ExpiryConfig config) async {
    await _firestore.collection('queues').doc(queueId).update({
      'expiry': config.toMap(),
    });
  }

  Future<void> updateGoals(String queueId, QueueGoals? goals) async {
    final error = goals?.validate();
    if (error != null) throw FormatException(error.name);
    await _firestore.collection('queues').doc(queueId).update({
      'goals': goals == null ? FieldValue.delete() : goals.toMap(),
    });
  }

  Future<bool> _shouldAnonymizePhone(String queueId, bool? known) {
    return resolveAnonymizePhone(
      known: known ?? _anonymizeKnown[queueId],
      read: () async {
        final snap = await _firestore.collection('queues').doc(queueId).get();
        final value = snap.data()?['anonymizePhone'] == true;
        _anonymizeKnown[queueId] = value;
        return value;
      },
    );
  }

  Future<void> updateModeAndSlots(
    String queueId,
    QueueMode mode,
    List<QueueSlot> slots,
  ) async {
    final sorted = sortedSlots(slots);
    await _firestore.collection('queues').doc(queueId).update({
      'mode': mode.value,
      'slots': [for (final s in sorted) s.toMap()],
    });
  }

  Future<void> updateQueueInfo(
    String queueId, {
    required String name,
    String? description,
    required int avgServiceMin,
  }) async {
    final next = QueueInfo(
      name: name,
      description: description,
      avgServiceMin: avgServiceMin,
    );
    final docRef = _firestore.collection('queues').doc(queueId);
    final data = (await docRef.get()).data();
    if (data == null || data['ownerId'] != _uid) {
      throw StateError('not the owner of $queueId');
    }
    final current = Queue.fromDoc(queueId, data);
    final changes = next.changesFrom(
      QueueInfo(
        name: current.name,
        description: current.description,
        avgServiceMin: current.avgServiceMin,
      ),
    );
    if (changes.isEmpty) return;
    final infoError = next.errorForChanges(changes);
    if (infoError != null) throw FormatException(infoError.name);
    await docRef.update(changes);
  }

  Future<Queue> duplicateQueue(String queueId, {required String name}) async {
    final doc = await _firestore.collection('queues').doc(queueId).get();
    final data = doc.data();
    if (data == null || data['ownerId'] != _uid) {
      throw StateError('not the owner of $queueId');
    }
    final source = Queue.fromDoc(queueId, data);
    return createQueue(
      name: name,
      description: source.description,
      avgServiceMin: source.avgServiceMin,
      maxWaiting: source.maxWaiting,
      groupId: source.groupId,
      mode: source.mode,
      slots: source.slots.take(maxQueueSlots).toList(),
      schedule: source.schedule,
      brandColor: source.brandColor,
      alerts: source.alerts,
      expiry: source.expiry,
      goals: source.goals,
    );
  }

  Future<void> deleteQueue(String queueId) =>
      (deleteService ?? DeleteService.instance).deleteQueue(queueId);

  Stream<Queue> watchQueue(String queueId) {
    return _firestore
        .collection('queues')
        .doc(queueId)
        .snapshots()
        .where((d) => d.exists && d.data() != null)
        .map((d) {
          final queue = Queue.fromDoc(d.id, d.data()!);
          _anonymizeKnown[d.id] = queue.anonymizePhone;
          return queue;
        });
  }

  Stream<bool> watchQueueExists(String queueId) {
    return _firestore
        .collection('queues')
        .doc(queueId)
        .snapshots()
        .map((d) => d.exists && d.data() != null);
  }

  Future<({Queue queue, bool isOwner})?> resolveAccess(String queueId) async {
    final uid = _uid;
    try {
      final doc = _firestore.collection('queues').doc(queueId);
      final operator = await doc.collection('operators').doc(uid).get();
      final snap = await doc.get();
      if (!snap.exists || snap.data() == null) return null;
      final queue = Queue.fromDoc(snap.id, snap.data()!);
      if (queue.ownerId == uid) return (queue: queue, isOwner: true);
      if (operator.exists) return (queue: queue, isOwner: false);
      return null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied' || e.code == 'not-found') return null;
      rethrow;
    }
  }

  Stream<List<QueueEntry>> watchEntries(String queueId) {
    return retryOnPermissionDenied(() => _watchEntriesOnce(queueId));
  }

  Stream<List<QueueEntry>> _watchEntriesOnce(String queueId) {
    return _rtdb
        .ref('queues/$queueId/entries')
        .orderByChild('ticket')
        .onValue
        .map((event) {
          final map = event.snapshot.value as Map<dynamic, dynamic>?;
          if (map == null) return <QueueEntry>[];
          return map.entries.map((e) {
            return QueueEntry.fromSnapshot(
              e.key,
              e.value as Map<dynamic, dynamic>,
            );
          }).toList()..sort(QueueEntry.compareInQueue);
        });
  }

  Stream<List<HistoryEntry>> watchHistory(String queueId, {int limit = 200}) {
    return _firestore
        .collection('queues')
        .doc(queueId)
        .collection('history')
        .orderBy('finishedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => HistoryEntry.fromDoc(d.id, d.data()))
              .toList(),
        );
  }

  static const int historyFetchLimit = 500;

  Future<List<HistoryEntry>> fetchHistory(
    String queueId, {
    int limit = historyFetchLimit,
  }) async {
    final snap = await _firestore
        .collection('queues')
        .doc(queueId)
        .collection('history')
        .orderBy('finishedAt', descending: true)
        .limit(limit)
        .get();
    return snap.docs.map((d) => HistoryEntry.fromDoc(d.id, d.data())).toList();
  }

  Future<List<QueueFeedback>> fetchFeedback(String queueId) async {
    final snap = await _firestore
        .collection('queues')
        .doc(queueId)
        .collection('feedback')
        .get();
    return snap.docs.map((d) => QueueFeedback.fromDoc(d.id, d.data())).toList();
  }

  Stream<List<QueueFeedback>> watchFeedback(String queueId) {
    return _firestore
        .collection('queues')
        .doc(queueId)
        .collection('feedback')
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((d) => QueueFeedback.fromDoc(d.id, d.data()))
              .toList(),
        );
  }

  Stream<bool> watchConnection() {
    return _rtdb
        .ref('.info/connected')
        .onValue
        .map((event) => event.snapshot.value == true);
  }

  Stream<int> watchWaitingCount(String queueId) => waitingCountStream(
    metaCount: _rtdb
        .ref('queues/$queueId/meta/waitingCount')
        .onValue
        .map((event) => event.snapshot.value),
    publicNode: () => _rtdb
        .ref('queues/$queueId/public')
        .onValue
        .map((event) => event.snapshot.value),
  );

  Stream<double?> watchAvgServiceMinAuto(String queueId) =>
      _rtdb.ref('queues/$queueId/meta/avgServiceMinAuto').onValue.map((event) {
        final v = event.snapshot.value;
        return v is num && v.isFinite && v > 0 ? v.toDouble() : null;
      });

  Stream<int?> watchServing(String queueId) =>
      _rtdb.ref('queues/$queueId/meta/serving').onValue.map((event) {
        final v = event.snapshot.value;
        return v is num && v > 0 ? v.toInt() : null;
      });

  Future<QueueEntry?> callNext(String queueId) async {
    final metaRef = _rtdb.ref('queues/$queueId/meta');
    final entriesRef = _rtdb.ref('queues/$queueId/entries');

    await _ensureOwnerMirrorIfOwner(queueId);
    final query = entriesRef.orderByChild('status').equalTo('waiting');
    final snap = await query.get();
    final map = snap.value as Map<dynamic, dynamic>?;
    if (map == null || map.isEmpty) return null;

    final candidates = map.entries.map((e) {
      return QueueEntry.fromSnapshot(e.key, e.value as Map<dynamic, dynamic>);
    }).toList()..sort(QueueEntry.compareInQueue);

    for (final candidate in candidates) {
      final claimed = await _claimEntry(entriesRef.child(candidate.id));
      if (claimed == null) continue;
      await _advanceServing(metaRef, claimed.ticket);
      unawaited(AnalyticsController.instance.service.entryCalled(queueId));
      return claimed;
    }
    return null;
  }

  Future<QueueEntry?> callEntry(String queueId, QueueEntry entry) async {
    await _ensureOwnerMirrorIfOwner(queueId);
    final claimed = await _claimEntry(
      _rtdb.ref('queues/$queueId/entries/${entry.id}'),
    );
    if (claimed == null) return null;
    await _advanceServing(_rtdb.ref('queues/$queueId/meta'), claimed.ticket);
    unawaited(AnalyticsController.instance.service.entryCalled(queueId));
    return claimed;
  }

  Future<void> recallEntry(String queueId, QueueEntry entry) async {
    await _ensureOwnerMirrorIfOwner(queueId);
    await _rtdb.ref('queues/$queueId/entries/${entry.id}').update({
      'recalledAt': ServerValue.timestamp,
      'recalls': ServerValue.increment(1),
    });
  }

  Future<void> moveEntryToEnd(String queueId, QueueEntry entry) async {
    await _ensureOwnerMirrorIfOwner(queueId);
    await _rtdb.ref('queues/$queueId/entries/${entry.id}').update({
      'order': ServerValue.timestamp,
      'skips': ServerValue.increment(1),
    });
  }

  Future<void> _advanceServing(DatabaseReference metaRef, int ticket) async {
    await metaRef.child('serving').runTransaction((current) {
      final serving = (current as num?)?.toInt() ?? 0;
      if (ticket <= serving) return Transaction.abort();
      return Transaction.success(ticket);
    }, applyLocally: false);
    await metaRef.update({'updatedAt': ServerValue.timestamp});
  }

  Future<QueueEntry?> _claimEntry(DatabaseReference entryRef) async {
    final uid = _uid;
    final now = serverNowMs(
      await _serverTimeOffset(),
      DateTime.now().millisecondsSinceEpoch,
    );
    final result = await entryRef.runTransaction((current) {
      if (current == null) return Transaction.success(null);
      final data = claimedEntryData(current, uid, now);
      return data == null ? Transaction.abort() : Transaction.success(data);
    }, applyLocally: false);

    final value = result.snapshot.value;
    if (!result.committed || value is! Map) return null;
    final entry = QueueEntry.fromSnapshot(result.snapshot.key!, value);
    if (entry.status != EntryStatus.called || entry.operatorId != uid) {
      return null;
    }
    return entry;
  }

  @visibleForTesting
  Future<Object?> Function()? serverTimeOffsetReader;

  Future<Object?> _readServerTimeOffset() async =>
      (await _rtdb.ref('.info/serverTimeOffset').get()).value;

  Future<Object?> _serverTimeOffset() async {
    try {
      return await (serverTimeOffsetReader ?? _readServerTimeOffset)().timeout(
        const Duration(seconds: 2),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _finishEntry(
    String queueId,
    QueueEntry entry,
    EntryStatus result, {
    bool? anonymizePhone,
  }) async {
    final entryRef = _rtdb.ref('queues/$queueId/entries/${entry.id}');
    await _ensureOwnerMirrorIfOwner(queueId);
    final check = checkFinishable((await entryRef.get()).value, result);
    if (check == FinishCheck.gone) return;
    if (check == FinishCheck.changed) throw const EntryChangedException();
    await _archiveEntry(queueId, entry, result, anonymizePhone: anonymizePhone);
    final uid = _uid;
    final claim = await entryRef.runTransaction((current) {
      if (current == null) return Transaction.success(null);
      final next = finishedEntryData(current, result, uid);
      return next == null ? Transaction.abort() : Transaction.success(next);
    }, applyLocally: false);
    if (!claim.committed) {
      final after = checkFinishable(claim.snapshot.value, result);
      if (after == FinishCheck.changed) throw const EntryChangedException();
      if (after == FinishCheck.gone) return;
    }
    await entryRef.remove();
  }

  Future<void> markServed(
    String queueId,
    QueueEntry entry, {
    bool? anonymizePhone,
  }) async {
    await _finishEntry(
      queueId,
      entry,
      EntryStatus.served,
      anonymizePhone: anonymizePhone,
    );
    unawaited(AnalyticsController.instance.service.entryServed(queueId));
  }

  Future<void> markNoShow(
    String queueId,
    QueueEntry entry, {
    bool? anonymizePhone,
  }) async {
    await _finishEntry(
      queueId,
      entry,
      EntryStatus.noShow,
      anonymizePhone: anonymizePhone,
    );
  }

  Future<void> _archiveEntry(
    String queueId,
    QueueEntry entry,
    EntryStatus result, {
    bool? anonymizePhone,
  }) async {
    final anonymize = await _shouldAnonymizePhone(queueId, anonymizePhone);
    try {
      await _firestore
          .collection('queues')
          .doc(queueId)
          .collection('history')
          .doc(entry.id)
          .set({
            'ticket': entry.ticket,
            'name': entry.name,
            'phone': anonymize ? null : entry.phone,
            'result': result.value,
            'joinedAt': Timestamp.fromDate(entry.joinedAt),
            'calledAt': historyTimestamp(entry.calledAt),
            'calledBy': entry.operatorId,
            'operatorId': _uid,
            'finishedAt': FieldValue.serverTimestamp(),
            if (entry.recalls > 0) 'recalls': entry.recalls,
            if (entry.skips > 0) 'skips': entry.skips,
            if (entry.estimateMin != null) 'estimateMin': entry.estimateMin,
          });
    } on FirebaseException catch (e) {
      if (e.code != 'permission-denied') rethrow;
    }
  }

  String queueJoinUrl(String queueId) => joinUrl(queueId);
}
