import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rackbox/anchored_select.dart';
import 'package:rackbox/main.dart' hide main;
import 'package:rackbox/server.dart';

void main() {
  const control = BorderRadius.all(Radius.circular(12));
  const panel = BorderRadius.all(Radius.circular(18));

  for (final brightness in Brightness.values) {
    testWidgets('Overview menu and profile fields in ${brightness.name}', (tester) async {
      final mobile = brightness == Brightness.dark;
      await tester.binding.setSurfaceSize(mobile ? const Size(340, 700) : const Size(1080, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final server = Server(id: 'test', name: 'Atlas', host: '192.0.2.10',
        port: 22, user: 'admin', password: 'example', group: 'Production');
      addTearDown(server.dispose);
      await tester.pumpWidget(MaterialApp(
        theme: rackTheme(brightness),
        home: Scaffold(body: Builder(builder: (context) => Center(child: SizedBox(
          width: 380, height: 360,
          child: ServerCard(server: server, compact: mobile, onRemove: () {},
            onEdit: () => showDialog<Server>(context: context,
              builder: (_) => AddServerDialog(existing: server))),
        )))),
      ));
      final menu = find.byType(PopupMenuButton<String>);
      final button = tester.widget<PopupMenuButton<String>>(menu);
      expect((button.shape! as RoundedRectangleBorder).borderRadius, control);
      expect(button.clipBehavior, Clip.antiAlias);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      expect(find.text('Remove profile'), findsOneWidget);
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      final dialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
      expect((dialog.shape! as RoundedRectangleBorder).borderRadius, panel);
      final picker = find.byType(AnchoredSelect<String>);
      expect(tester.getRect(find.text('Group (optional)')).overlaps(tester.getRect(picker)), isFalse);
      void checkFields(int count) {
        final fields = tester.widgetList<TextField>(find.byType(TextField));
        expect(fields.length, count);
        for (final field in fields) {
          final d = field.decoration!;
          for (final outline in [d.border, d.enabledBorder, d.focusedBorder, d.errorBorder, d.focusedErrorBorder]) {
            expect((outline! as OutlineInputBorder).borderRadius, control);
          }
        }
      }
      checkFields(5);
      final toggle = find.byType(SwitchListTile);
      await tester.ensureVisible(toggle);
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      checkFields(6);
      expect(find.text('Private key (PEM / OpenSSH)'), findsOneWidget);
      await tester.tap(find.text('Save & connect'));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(AddServerDialog), findsNothing);
    });
  }
}
