import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:zimutales/main.dart";
import "package:zimutales/models.dart";

Widget _ecranCreation() => MaterialApp(
      theme: themeLecture(ThemeLecture.sepia),
      home: CreationScreen(
        reglages: Reglages(),
        profil: Profil(),
        onLivreCree: (_) {},
      ),
    );

Future<void> _choisirStyleBandeDessinee(WidgetTester tester) async {
  await tester.tap(find.text("Roman classique"));
  await tester.pumpAndSettle();
  await tester.tap(find.text("Bande dessinée").last);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets("Création standard : tous les champs présents, pas de carte BD", (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_ecranCreation());
    await tester.pumpAndSettle();

    expect(find.text("Illustrations de la bande dessinée"), findsNothing);
    expect(find.byType(TextField), findsNWidgets(3)); // titre, mots-clés, synopsis
    expect(find.text("Mots-clés"), findsOneWidget);
    expect(find.text("Synopsis / pitch (optionnel)"), findsOneWidget);
    expect(find.text("Nombre de pages"), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text("Générer avec l'IA"), findsOneWidget);
  });

  testWidgets("Création BD + IA libre : carte BD + tous les champs dessous", (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_ecranCreation());
    await tester.pumpAndSettle();
    await _choisirStyleBandeDessinee(tester);

    expect(find.text("Illustrations de la bande dessinée"), findsOneWidget);
    expect(find.textContaining("L'IA choisit un style graphique"), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text("Mots-clés"), findsOneWidget);
    expect(find.text("Synopsis / pitch (optionnel)"), findsOneWidget);
    expect(find.text("Nombre de pages"), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.textContaining("Plafond de 30 pages"), findsOneWidget);
    expect(find.text("Générer avec l'IA"), findsOneWidget);
  });

  testWidgets("Création BD + Mes modèles : bouton d'ajout + tous les champs dessous", (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_ecranCreation());
    await tester.pumpAndSettle();
    await _choisirStyleBandeDessinee(tester);
    await tester.tap(find.text("Mes modèles"));
    await tester.pumpAndSettle();

    expect(find.textContaining("Ajoutez 1 à 3 images modèles"), findsOneWidget);
    expect(find.text("Choisir des images modèles"), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text("Mots-clés"), findsOneWidget);
    expect(find.text("Synopsis / pitch (optionnel)"), findsOneWidget);
    expect(find.text("Nombre de pages"), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
    expect(find.text("Générer avec l'IA"), findsOneWidget);
  });
}
