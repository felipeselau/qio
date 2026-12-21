import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qio_app/models/queue.dart';
import 'package:qio_app/models/queue_entry.dart';
import 'package:qio_app/screens/queue_panel_screen.dart';
import 'package:qio_app/widgets/queue_panel/animated_entry_list.dart';
import 'package:qio_app/widgets/queue_panel/waiting_tile.dart';

import '../helpers/fake_services.dart';
import '../helpers/pump_app.dart';

const tall = Size(390, 2600);

Future<void> tick(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

QueuePanelScreen panel(
  FakeQueueService queues, {
  bool isOwner = true,
  FakeOperatorService? operators,
}) => QueuePanelScreen(
  queueId: 'q1',
  queueName: 'Padaria',
  isOwner: isOwner,
  queues: queues,
  operators: operators ?? FakeOperatorService(),
  groups: FakeGroupService(),
  showTour: false,
);

FakeQueueService service({
  QueueStatus status = QueueStatus.open,
  List<QueueEntry> entries = const [],
}) => FakeQueueService(
  queues: {'q1': fakeQueue('q1', name: 'Padaria', status: status)},
  entries: {'q1': entries},
);

void main() {
  testWidgets('open queue with nobody shows the empty state', (tester) async {
    final queues = service();
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('Padaria'), findsWidgets);
    expect(find.text('Aberta'), findsOneWidget);
    expect(find.text('Última senha chamada'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Ninguém na fila'), findsOneWidget);
    expect(find.text('Na fila'), findsOneWidget);
    expect(find.byKey(const ValueKey('pill-call-next')), findsNothing);
    expect(find.text('Chamar próximo'), findsNothing);
    expect(queues.calls, contains('ensureMirror:q1'));
  });

  testWidgets('waiting entries are listed with the counter', (tester) async {
    final queues = service(
      entries: [
        fakeEntry('e1', 1, name: 'Ana'),
        fakeEntry('e2', 2, name: 'Bruno'),
      ],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('Na fila'), findsOneWidget);
    expect(find.byKey(const ValueKey('board-next')), findsOneWidget);
    expect(find.text('Próxima: 1 · Ana'), findsOneWidget);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Bruno'), findsOneWidget);
    expect(find.text('Ninguém na fila'), findsNothing);
  });

  testWidgets('call next triggers the service', (tester) async {
    final queues = service(entries: [fakeEntry('e1', 1, name: 'Ana')]);
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-call-next')));
    await tick(tester);
    expect(queues.calls, contains('callNext:q1'));
  });

  testWidgets('call next with empty result shows a snackbar', (tester) async {
    final queues = service(entries: [fakeEntry('e1', 1, name: 'Ana')]);
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-call-next')));
    await tick(tester);
    expect(find.text('Ninguém na fila'), findsOneWidget);
  });

  testWidgets('call next failure shows the generic error', (tester) async {
    final queues = service(entries: [fakeEntry('e1', 1, name: 'Ana')])
      ..callNextError = Exception('x');
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-call-next')));
    await tick(tester);
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('called entry shows the current card and can be served', (
    tester,
  ) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('Chamando agora'), findsOneWidget);
    expect(find.text('Chamar de novo'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    expect(queues.calls, isNot(contains('served:e1')));
    expect(find.text('Ana marcado como atendido'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(queues.calls, contains('served:e1'));
  });

  testWidgets('undo cancels the pending served action', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    expect(find.text('Chamando agora'), findsNothing);
    await tester.tap(find.text('Desfazer'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 6));
    expect(queues.calls.where((c) => c.startsWith('served')), isEmpty);
    expect(find.text('Chamando agora'), findsOneWidget);
  });

  testWidgets('no-show also waits before archiving', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-no-show')));
    await tick(tester);
    expect(queues.calls, isNot(contains('noShow:e1')));
    await tester.pump(const Duration(seconds: 5));
    expect(queues.calls, contains('noShow:e1'));
  });

  testWidgets('leaving the screen flushes the pending action', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    expect(queues.calls, isNot(contains('served:e1')));
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(queues.calls, contains('served:e1'));
  });

  testWidgets('finish failure shows the mapped error message', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    )..finishError = FirebaseException(plugin: 'test', code: 'unavailable');
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    await tester.pump(const Duration(seconds: 5));
    await tick(tester);
    expect(
      find.text('Sem conexão. Verifique a internet e tente novamente.'),
      findsOneWidget,
    );
  });

  testWidgets('call next is disabled while an entry is being served', (
    tester,
  ) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.byKey(const ValueKey('pill-call-next')), findsNothing);
    expect(find.byKey(const ValueKey('pill-served')), findsOneWidget);
    expect(queues.calls, isNot(contains('callNext:q1')));
  });

  testWidgets('closed queue shows hint and reopen for the owner', (
    tester,
  ) async {
    final queues = service(status: QueueStatus.closed);
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('Fila fechada'), findsOneWidget);
    expect(
      find.text('A fila está fechada. Você pode reabri-la ou excluí-la.'),
      findsOneWidget,
    );
    expect(find.text('Excluir fila'), findsNothing);
    expect(find.text('Chamar próximo'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('pill-reopen')));
    await tick(tester);
    expect(queues.calls, contains('status:q1:open'));
  });

  testWidgets('closed queue for an operator hides owner controls', (
    tester,
  ) async {
    final queues = service(status: QueueStatus.closed);
    await pumpApp(tester, panel(queues, isOwner: false), size: tall);
    await tick(tester);
    expect(
      find.text('A fila está fechada. Aguarde o dono reabrir.'),
      findsOneWidget,
    );
    expect(find.text('Excluir fila'), findsNothing);
    expect(find.text('Reabrir'), findsNothing);
  });

  testWidgets('paused queue offers reopen', (tester) async {
    final queues = service(status: QueueStatus.paused);
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('Pausada'), findsOneWidget);
    await tester.tap(find.byTooltip('Mais ações'));
    await tick(tester);
    await tester.tap(find.text('Reabrir'));
    await tick(tester);
    expect(queues.calls, contains('status:q1:open'));
  });

  testWidgets('operator without access sees the access-ended dialog', (
    tester,
  ) async {
    final queues = service();
    final operators = FakeOperatorService();
    addTearDown(operators.access.close);
    await pumpApp(
      tester,
      panel(queues, isOwner: false, operators: operators),
      size: tall,
    );
    operators.access.add(false);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tick(tester);
    expect(find.text('Acesso encerrado'), findsOneWidget);
  });

  testWidgets('renders in English dark at 320 width', (tester) async {
    final queues = service(entries: [fakeEntry('e1', 1, name: 'Ana')]);
    await pumpApp(
      tester,
      panel(queues),
      locale: const Locale('en'),
      themeMode: ThemeMode.dark,
      size: const Size(320, 1800),
    );
    await tick(tester);
    expect(find.text('Call next'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('double tap schedules a single finish', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    final button = find.byKey(const ValueKey('pill-served'));
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tick(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(queues.calls.where((c) => c == 'served:e1'), hasLength(1));
  });

  testWidgets('a second pending action flushes the first', (tester) async {
    final queues = service(
      entries: [
        fakeEntry(
          'e1',
          1,
          name: 'Ana',
          status: EntryStatus.called,
          operatorId: 'o1',
        ),
        fakeEntry(
          'e2',
          2,
          name: 'Bia',
          status: EntryStatus.called,
          operatorId: 'o1',
        ),
      ],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    Future<void> finishFirstOther() async {
      await tester.tap(find.byType(WaitingTile).first);
      await tick(tester);
      await tester.tap(find.byKey(const ValueKey('entry-action-served')));
      await tick(tester);
    }

    await finishFirstOther();
    expect(queues.calls, isNot(contains('served:e1')));
    await finishFirstOther();
    expect(queues.calls, contains('served:e1'));
    expect(queues.calls, isNot(contains('served:e2')));
    expect(find.text('Bia marcado como atendido'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(queues.calls, contains('served:e2'));
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('call next flushes a pending finish first', (tester) async {
    final queues = service(
      entries: [
        fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called),
        fakeEntry('e2', 2, name: 'Bia'),
      ],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-call-next')));
    await tick(tester);
    final relevant = queues.calls
        .where((c) => c.startsWith('served') || c.startsWith('callNext'))
        .toList();
    expect(relevant, ['served:e1', 'callNext:q1']);
    await tester.pump(const Duration(seconds: 6));
  });

  testWidgets('app lifecycle pause flushes the pending action', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(queues.calls, contains('served:e1'));
  });

  testWidgets('leaving removes the undo snackbar', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    expect(find.text('Desfazer'), findsOneWidget);
    await pumpApp(tester, const Scaffold(), size: tall);
    await tick(tester);
    expect(find.text('Desfazer'), findsNothing);
    expect(queues.calls, contains('served:e1'));
  });

  testWidgets('failure while flushing on leave still reports the error', (
    tester,
  ) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    )..finishError = FirebaseException(plugin: 'test', code: 'unavailable');
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    await pumpApp(tester, const Scaffold(), size: tall);
    await tick(tester);
    await tick(tester);
    expect(
      find.text('Sem conexão. Verifique a internet e tente novamente.'),
      findsOneWidget,
    );
  });

  testWidgets('losing access discards the pending action', (tester) async {
    final queues = service(
      entries: [
        fakeEntry(
          'e1',
          1,
          name: 'Ana',
          status: EntryStatus.called,
          operatorId: 'uid-1',
        ),
      ],
    );
    final operators = FakeOperatorService();
    addTearDown(operators.access.close);
    await pumpApp(
      tester,
      panel(queues, isOwner: false, operators: operators),
      size: tall,
    );
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    operators.access.add(false);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tick(tester);
    await tester.pump(const Duration(seconds: 6));
    await pumpApp(tester, const Scaffold(), size: tall);
    await tick(tester);
    expect(queues.calls.where((c) => c.startsWith('served')), isEmpty);
  });

  testWidgets('inactive does not flush the pending action', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(queues.calls, isNot(contains('served:e1')));
    await tester.pump(const Duration(seconds: 6));
    expect(queues.calls, contains('served:e1'));
  });

  testWidgets('failed archive keeps the entry visible and reports', (
    tester,
  ) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    )..finishError = FirebaseException(plugin: 'test', code: 'unavailable');
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    expect(find.text('Chamando agora'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tick(tester);
    expect(find.text('Chamando agora'), findsOneWidget);
    expect(
      find.text('Sem conexão. Verifique a internet e tente novamente.'),
      findsOneWidget,
    );
    queues.finishError = null;
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    await tester.pump(const Duration(seconds: 6));
    expect(queues.calls, contains('served:e1'));
  });

  testWidgets('finish timeout reports offline and restores the entry', (
    tester,
  ) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    )..finishGate = Completer<void>().future;
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    await tester.tap(find.byKey(const ValueKey('pill-served')));
    await tick(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Chamando agora'), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    await tick(tester);
    expect(find.text('Chamando agora'), findsOneWidget);
    expect(
      find.text('Sem conexão. Verifique a internet e tente novamente.'),
      findsOneWidget,
    );
  });

  testWidgets('idle board shows the last called ticket and the next one', (
    tester,
  ) async {
    final queues = service(
      entries: [
        fakeEntry('e1', 216, name: 'Henrique Ferreira'),
        fakeEntry('e2', 217, name: 'Bia'),
      ],
    )..serving = 215;
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('Última senha chamada'), findsOneWidget);
    expect(find.text('215'), findsOneWidget);
    expect(find.text('Próxima: 216 · Henrique Ferreira'), findsOneWidget);
    expect(find.byKey(const ValueKey('pill-call-next')), findsOneWidget);
    expect(find.text('~20 min de espera'), findsOneWidget);
  });

  testWidgets('idle board without serving shows a dash and the next', (
    tester,
  ) async {
    final queues = service(entries: [fakeEntry('e1', 3, name: 'Ana')]);
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('—'), findsOneWidget);
    expect(find.text('Próxima: 3 · Ana'), findsOneWidget);
  });

  testWidgets('empty queue hides the call pill and the estimate', (
    tester,
  ) async {
    final queues = service()..serving = 9;
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.text('9'), findsOneWidget);
    expect(find.text('Ninguém na fila'), findsOneWidget);
    expect(find.byKey(const ValueKey('pill-call-next')), findsNothing);
    expect(find.textContaining('de espera'), findsNothing);
  });

  testWidgets('stale entry shows the date in the list', (tester) async {
    final queues = service(entries: [fakeEntry('e1', 1, name: 'Ana')]);
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.textContaining('Desde '), findsOneWidget);
  });

  testWidgets('waiting block ends with its last row', (tester) async {
    final queues = service(
      entries: [
        fakeEntry('e1', 1, name: 'Ana'),
        fakeEntry('e2', 2, name: 'Bruno'),
      ],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    final block = tester.getRect(find.byType(EntryCell).last);
    final last = tester.getRect(find.byType(WaitingTile).last);
    expect(block.bottom, last.bottom);
  });

  testWidgets('header estimate hugs the right edge', (tester) async {
    final queues = service(entries: [fakeEntry('e1', 1, name: 'Ana')]);
    await pumpApp(tester, panel(queues), size: const Size(800, 2600));
    await tick(tester);
    final estimate = tester.getRect(find.textContaining('de espera'));
    final block = tester.getRect(find.byType(EntryCell).last);
    expect(estimate.right, closeTo(block.right - 4, 1));
  });

  testWidgets('pill labels stay whole with large text at 320', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: const Size(320, 700));
    await tick(tester);
    for (final label in ['Não compareceu', 'Atendido']) {
      final paragraph = tester.renderObject<RenderParagraph>(find.text(label));
      expect(paragraph.didExceedMaxLines, isFalse, reason: label);
    }
  });

  testWidgets('long queue builds only the visible rows', (tester) async {
    final queues = service(
      entries: [for (var i = 1; i <= 500; i++) fakeEntry('e$i', i)],
    );
    await pumpApp(tester, panel(queues));
    await tick(tester);
    expect(
      find.byType(WaitingTile, skipOffstage: false).evaluate().length,
      lessThan(50),
    );
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('entry-row-e500')),
      2000,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('entry-row-e500')), findsOneWidget);
  });

  testWidgets('stale called entry shows the date on the board', (tester) async {
    final queues = service(
      entries: [fakeEntry('e1', 1, name: 'Ana', status: EntryStatus.called)],
    );
    await pumpApp(tester, panel(queues), size: tall);
    await tick(tester);
    expect(find.textContaining('Chamada desde '), findsOneWidget);
    expect(find.textContaining('min'), findsNothing);
  });

  testWidgets('wide layout centers both columns and drops the pill ring', (
    tester,
  ) async {
    final queues = service(
      entries: [
        fakeEntry('e1', 1, name: 'Ana'),
        fakeEntry('e2', 2),
      ],
    );
    await pumpApp(tester, panel(queues), size: const Size(1600, 900));
    await tick(tester);
    final board = tester.getRect(find.byKey(const ValueKey('call-board')));
    final back = tester.getRect(find.byType(BackButton));
    final menu = tester.getRect(find.byTooltip('Mais ações'));
    expect(board.left, 266);
    expect(board.width, 368);
    expect(back.left, closeTo(250, 8));
    expect(menu.right, closeTo(1350, 12));
    final pill = find.byKey(const ValueKey('pill-call-next'));
    expect(pill, findsOneWidget);
    expect(
      find
          .ancestor(of: pill, matching: find.byType(DecoratedBox))
          .evaluate()
          .where((e) {
            final d = (e.widget as DecoratedBox).decoration;
            return d is BoxDecoration && d.border != null;
          }),
      isEmpty,
    );
  });
}
