/// Modèles de données de Zimutales.
library models;

enum ThemeLecture { blanc, sepia, gris, noir }

class Choix {
  final String label;
  final int vers; // index de la page cible (base 0)

  Choix({required this.label, required this.vers});

  Map<String, dynamic> toJson() => {"label": label, "vers": vers};
  factory Choix.fromJson(Map<String, dynamic> j) =>
      Choix(label: j["label"] as String, vers: j["vers"] as int);
}

class PageLivre {
  final String texte;
  final List<Choix> choix; // vide en livre standard
  final bool fin;

  PageLivre({required this.texte, this.choix = const [], this.fin = false});

  Map<String, dynamic> toJson() => {
        "texte": texte,
        "choix": choix.map((c) => c.toJson()).toList(),
        "fin": fin,
      };
  factory PageLivre.fromJson(Map<String, dynamic> j) => PageLivre(
        texte: j["texte"] as String,
        choix: ((j["choix"] as List?) ?? [])
            .map((c) => Choix.fromJson(c as Map<String, dynamic>))
            .toList(),
        fin: j["fin"] as bool? ?? false,
      );
}

class Livre {
  final String id;
  final String titre;
  final String genre;
  final String style;
  final String motsCles;
  final String synopsis;
  final bool interactif;
  final String hero;
  final int createdAt;
  final List<PageLivre> pages;
  int progression; // index de la page en cours

  Livre({
    required this.id,
    required this.titre,
    required this.genre,
    required this.style,
    required this.motsCles,
    required this.synopsis,
    required this.interactif,
    required this.hero,
    required this.createdAt,
    required this.pages,
    this.progression = 0,
  });

  Map<String, dynamic> toJson() => {
        "id": id,
        "titre": titre,
        "genre": genre,
        "style": style,
        "motsCles": motsCles,
        "synopsis": synopsis,
        "interactif": interactif,
        "hero": hero,
        "createdAt": createdAt,
        "pages": pages.map((p) => p.toJson()).toList(),
        "progression": progression,
      };
  factory Livre.fromJson(Map<String, dynamic> j) => Livre(
        id: j["id"] as String,
        titre: j["titre"] as String,
        genre: j["genre"] as String,
        style: j["style"] as String,
        motsCles: j["motsCles"] as String? ?? "",
        synopsis: j["synopsis"] as String? ?? "",
        interactif: j["interactif"] as bool? ?? false,
        hero: j["hero"] as String? ?? "",
        createdAt: j["createdAt"] as int? ?? 0,
        pages: ((j["pages"] as List?) ?? [])
            .map((p) => PageLivre.fromJson(p as Map<String, dynamic>))
            .toList(),
        progression: j["progression"] as int? ?? 0,
      );
}

class Profil {
  String nom;
  bool etreHero;

  Profil({this.nom = "", this.etreHero = true});

  Map<String, dynamic> toJson() => {"nom": nom, "etreHero": etreHero};
  factory Profil.fromJson(Map<String, dynamic> j) => Profil(
        nom: j["nom"] as String? ?? "",
        etreHero: j["etreHero"] as bool? ?? true,
      );
}

class Reglages {
  ThemeLecture theme;
  double fontSize;
  int maxPages; // plafond du nombre de pages par livre (création)
  String apiModel;
  String apiKey; // BYOK : stockée uniquement sur l'appareil
  bool useApi; // appeler l'API réelle si une clé est renseignée
  double luminosite; // 0.6..1.0 : voile sombre façon luminosité d'écran

  Reglages({
    this.theme = ThemeLecture.sepia,
    this.fontSize = 18,
    this.maxPages = 30,
    this.apiModel = "mistral-small-latest",
    this.apiKey = "",
    this.useApi = false,
    this.luminosite = 1.0,
  });

  Reglages copyWith({
    ThemeLecture? theme,
    double? fontSize,
    int? maxPages,
    String? apiModel,
    String? apiKey,
    bool? useApi,
    double? luminosite,
  }) =>
      Reglages(
        theme: theme ?? this.theme,
        fontSize: fontSize ?? this.fontSize,
        maxPages: maxPages ?? this.maxPages,
        apiModel: apiModel ?? this.apiModel,
        apiKey: apiKey ?? this.apiKey,
        useApi: useApi ?? this.useApi,
        luminosite: luminosite ?? this.luminosite,
      );

  Map<String, dynamic> toJson() => {
        "theme": theme.name,
        "fontSize": fontSize,
        "maxPages": maxPages,
        "apiModel": apiModel,
        "apiKey": apiKey,
        "useApi": useApi,
        "luminosite": luminosite,
      };
  factory Reglages.fromJson(Map<String, dynamic> j) => Reglages(
        theme: ThemeLecture.values.firstWhere(
          (t) => t.name == j["theme"],
          orElse: () => ThemeLecture.sepia,
        ),
        fontSize: (j["fontSize"] as num?)?.toDouble() ?? 18,
        maxPages: j["maxPages"] as int? ?? 30,
        apiModel: j["apiModel"] as String? ?? "mistral-small-latest",
        apiKey: j["apiKey"] as String? ?? "",
        useApi: j["useApi"] as bool? ?? false,
        luminosite: (j["luminosite"] as num?)?.toDouble() ?? 1.0,
      );
}

/// Configuration envoyée à la création d'un livre.
class ConfigLivre {
  final String titre;
  final String genre;
  final String style;
  final String motsCles;
  final String synopsis;
  final bool interactif;
  final int nbPages;
  final String hero;

  ConfigLivre({
    required this.titre,
    required this.genre,
    required this.style,
    required this.motsCles,
    required this.synopsis,
    required this.interactif,
    required this.nbPages,
    required this.hero,
  });
}
