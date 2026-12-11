import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:transmission_numerique/models/transmission.dart';
import 'package:transmission_numerique/pages/cahier_page.dart';

void main() {
  final sampleDon = Transmission(
    id: 'test-1',
    type: TransmissionType.don,
    equipmentType: 'Écran',
    equipmentModel: '24 pouces',
    customEquipment: null,
    quantity: 1,
    beneficiary: 'Jean Dupont',
    content: 'Donation écran',
    author: 'agent1',
    createdAt: DateTime(2025, 1, 15, 10, 30),
    loanStatus: null,
    returnedAt: null,
    returnedBy: null,
  );

  final samplePret = Transmission(
    id: 'test-2',
    type: TransmissionType.pret,
    equipmentType: 'Ordinateur',
    equipmentModel: 'Latitude',
    customEquipment: null,
    quantity: 1,
    beneficiary: 'Marie Martin',
    content: 'Prêt ordinateur',
    author: 'agent1',
    createdAt: DateTime(2025, 1, 15, 11, 0),
    loanStatus: LoanStatus.enCours,
    returnedAt: null,
    returnedBy: null,
  );

  testWidgets('TransmissionCard affiche les boutons de switch type et suppression pour un don',
      (WidgetTester tester) async {
    bool switchClicked = false;
    bool deleteClicked = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransmissionCard(
            transmission: sampleDon,
            onSwitchType: () => switchClicked = true,
            onDelete: () => deleteClicked = true,
          ),
        ),
      ),
    );

    expect(find.text('Changer en prêt'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);

    await tester.tap(find.text('Changer en prêt'));
    expect(switchClicked, isTrue);

    await tester.tap(find.text('Supprimer'));
    expect(deleteClicked, isTrue);
  });

  testWidgets('TransmissionCard affiche le bouton de changement en don et le bouton de retour pour un prêt',
      (WidgetTester tester) async {
    bool switchClicked = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransmissionCard(
            transmission: samplePret,
            onMarkReturned: () {},
            onSwitchType: () => switchClicked = true,
            onDelete: () {},
          ),
        ),
      ),
    );

    expect(find.text('Changer en don'), findsOneWidget);
    expect(find.text('Marquer comme rendu'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);

    await tester.tap(find.text('Changer en don'));
    expect(switchClicked, isTrue);
  });
}
