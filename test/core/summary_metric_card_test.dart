import 'package:budget_bites/core/theme/app_theme.dart';
import 'package:budget_bites/core/widgets/summary_metric_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('summary exposes one labelled, activatable semantic button', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      var activated = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SummaryMetricCard(
              label: 'Air hari ini',
              value: '0 / 2.000 ml',
              caption: '0% tercapai',
              progress: 0,
              icon: Icons.water_drop_outlined,
              background: Colors.white,
              foreground: Colors.black,
              semanticLabel: 'Buka pencatat air',
              onTap: () => activated = true,
            ),
          ),
        ),
      );
      final node = tester.getSemantics(
        find.bySemanticsLabel('Buka pencatat air'),
      );
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      tester.binding.platformDispatcher.onSemanticsActionEvent!(
        SemanticsActionEvent(
          viewId: tester.view.viewId,
          nodeId: node.id,
          type: SemanticsAction.tap,
        ),
      );
      await tester.pump();
      expect(activated, isTrue);
    } finally {
      semantics.dispose();
    }
  });
}
