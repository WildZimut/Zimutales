import "package:flutter_test/flutter_test.dart";
import "package:shared_preferences/shared_preferences.dart";
import "package:zimutales/main.dart";
import "package:zimutales/models.dart";
import "package:zimutales/services.dart";

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets("La bibliothèque démarre vide", (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ZimutalesApp());
    await tester.pumpAndSettle();
    expect(find.text("Ma bibliothèque"), findsOneWidget);
    expect(find.text("Bibliothèque vide"), findsOneWidget);
  });

  test("Le générateur simulé produit le nombre de pages demandé", () {
    final pages = Generateur.simuler(ConfigLivre(
      titre: "Test",
      genre: "Aventure",
      style: "Trépidant",
      motsCles: "phare, tempête",
      synopsis: "Un phare dans la tempête",
      interactif: true,
      nbPages: 12,
      hero: "Charlie",
    ));
    expect(pages.length, 12);
    expect(pages.last.fin, isTrue);
    expect(pages.where((p) => p.choix.isNotEmpty).length, greaterThan(0));
  });

  test("Le mode standard (non interactif) ne produit aucun choix", () {
    final pages = Generateur.simuler(ConfigLivre(
      titre: "Test",
      genre: "Conte",
      style: "Poétique",
      motsCles: "",
      synopsis: "",
      interactif: false,
      nbPages: 10,
      hero: "Charlie",
    ));
    expect(pages.length, 10);
    expect(pages.last.fin, isTrue);
    expect(pages.every((p) => p.choix.isEmpty), isTrue);
  });

  test("Sérialisation aller-retour d'un livre", () {
    final livre = Livre(
      id: "1",
      titre: "Le Phare",
      genre: "Aventure",
      style: "Trépidant",
      motsCles: "phare",
      synopsis: "",
      interactif: true,
      hero: "Charlie",
      createdAt: 42,
      pages: [PageLivre(texte: "Début", choix: [Choix(label: "Aller", vers: 1)], fin: false), PageLivre(texte: "Fin", fin: true)],
      progression: 1,
    );
    final back = Livre.fromJson(livre.toJson());
    expect(back.titre, "Le Phare");
    expect(back.pages.length, 2);
    expect(back.pages.first.choix.single.vers, 1);
    expect(back.progression, 1);
  });
}
