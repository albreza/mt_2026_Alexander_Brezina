import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fullshelves/main.dart';
import 'package:fullshelves/data/demo_data.dart';

void main() {
  testWidgets('Výber predajne otvorí hlavný prehľad a 5 navigačných záložiek', (tester) async {
    await tester.pumpWidget(const FullShelvesApp());
    expect(find.text('Moje predajne'), findsOneWidget);
    await tester.tap(find.text('Trnava – Centrum'));
    await tester.pumpAndSettle();
    expect(find.text('Prehľad predajne'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationDestination), findsNWidgets(5));
  });

  testWidgets('Spodná navigácia otvorí sklad a pracovné úlohy', (tester) async {
    await tester.pumpWidget(const FullShelvesApp());
    await tester.tap(find.text('Trnava – Centrum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zásoby').last);
    await tester.pumpAndSettle();
    expect(find.text('Skladové dávky'), findsOneWidget);
    await tester.tap(find.text('Úlohy').last);
    await tester.pumpAndSettle();
    expect(find.text('Pracovné úlohy'), findsOneWidget);
  });

  test('Zmena stavu úlohy sa prejaví v ukážkovom dátovom modeli', () {
    final demo = DemoStore();
    final task = demo.work.first;
    expect(task.done, isFalse);
    demo.toggleTask(task, true);
    expect(task.done, isTrue);
    demo.dispose();
  });

  test('Po pridaní dávky sa zvýši počet produktov aktuálnej predajne', () {
    final demo = DemoStore();
    final before = demo.stock.length;
    demo.saveBatch(product: 'Nový výrobok', lot: 'TEST', zone: 'Regál', count: 5,
      expiry: DateTime(2027, 1, 1), dateType: 'Min. trvanlivosť');
    expect(demo.stock.length, before + 1);
    expect(demo.stock.last.product, 'Nový výrobok');
    demo.dispose();
  });
  testWidgets('Pridanie predajne cez dialóg nezlyhá a zobrazí nový záznam', (tester) async {
    await tester.pumpWidget(const FullShelvesApp());
    await tester.tap(find.text('Pridať ukážkovú predajňu'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Nitra – Centrum');
    await tester.tap(find.widgetWithText(FilledButton, 'Pridať'));
    await tester.pumpAndSettle();
    expect(find.text('Nitra – Centrum'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });



  testWidgets('Pridanie úlohy validuje názov a nevytvára chybu pri zatvorení dialógu', (tester) async {
    await tester.pumpWidget(const FullShelvesApp());
    await tester.tap(find.text('Trnava – Centrum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Úlohy').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nová úloha'));
    await tester.pumpAndSettle();
    expect(find.text('Pridať pracovnú úlohu'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Pridať'));
    await tester.pumpAndSettle();
    expect(find.text('Zadaj názov úlohy.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Skontrolovať regál s jogurtmi');
    await tester.tap(find.widgetWithText(FilledButton, 'Pridať'));
    await tester.pumpAndSettle();
    expect(find.text('Skontrolovať regál s jogurtmi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pridanie plánu predajne funguje aj po opätovnom otvorení dialógu', (tester) async {
    await tester.pumpWidget(const FullShelvesApp());
    await tester.tap(find.text('Trnava – Centrum'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Plány').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pridať nový plán'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Zrušiť'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pridať nový plán'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Testovací sklad');
    await tester.tap(find.widgetWithText(FilledButton, 'Pridať'));
    await tester.pumpAndSettle();
    expect(find.text('Testovací sklad'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
