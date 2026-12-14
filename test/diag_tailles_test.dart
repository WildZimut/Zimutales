import "package:flutter/material.dart";
import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:zimutales/main.dart";
import "package:zimutales/models.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets("diag tailles page création BD + Mes modèles", (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: themeLecture(ThemeLecture.sepia),
      home: CreationScreen(reglages: Reglages(), profil: Profil(), onLivreCree: (_) {}),
    ));
    await tester.pumpAndSettle();
    debugPrint("DIAG viewport ListView=" + tester.getSize(find.byType(ListView).first).toString());
    await tester.tap(find.text("Roman classique"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Bande dessinée").last);
    await tester.pumpAndSettle();
    await tester.tap(find.text("Mes modèles"));
    await tester.pumpAndSettle();
    void dump(String tag, Finder f) {
      if (f.evaluate().isEmpty) { debugPrint("DIAG " + tag + " ABSENT"); return; }
      for (var i = 0; i < f.evaluate().length; i++) {
        debugPrint("DIAG " + tag + "[" + i.toString() + "] size=" + tester.getSize(f.at(i)).toString() + " top=" + tester.getTopLeft(f.at(i)).toString());
      }
    }
    dump("ListView", find.byType(ListView));
    dump("Card", find.byType(Card));
    dump("SegmentedButton", find.byType(SegmentedButton));
    dump("TextField", find.byType(TextField));
    dump("Slider", find.byType(Slider));
    dump("OutlinedButton", find.byType(OutlinedButton));
    dump("FilledButton", find.byType(FilledButton));
    dump("Wrap", find.byType(Wrap));
    dump("Row", find.byType(Row));
    dump("txt-NombrePages", find.text("Nombre de pages"));
    dump("txt-MotsCles", find.text("Mots-clés"));
    dump("txt-Synopsis", find.text("Synopsis / pitch (optionnel)"));
    dump("txt-Generer", find.text("Générer avec l'IA"));
    dump("txt-Ajoutez", find.textContaining("Ajoutez 1 à 3 images"));
    dump("txt-Choisir", find.text("Choisir des images modèles"));
    expect(1, 2, reason: "diag volontaire pour lire les tailles dans le commentaire CI");
  });
}
