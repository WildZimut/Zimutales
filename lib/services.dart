/// Persistance locale (shared_preferences) + génération des livres
/// (simulée en local, ou via l'API Mistral si une clé BYOK est renseignée).
library services;

import "dart:convert";

import "package:http/http.dart" as http;
import "package:shared_preferences/shared_preferences.dart";

import "models.dart";

class Stockage {
  static const _kLivres = "zimutales_livres";
  static const _kProfil = "zimutales_profil";
  static const _kReglages = "zimutales_reglages";

  static Future<List<Livre>> chargerLivres() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_kLivres);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list
          .map((e) => Livre.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> sauvegarderLivres(List<Livre> livres) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(
      _kLivres,
      jsonEncode(livres.map((l) => l.toJson()).toList()),
    );
  }

  static Future<Profil> chargerProfil() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_kProfil);
    if (raw == null) return Profil();
    try {
      return Profil.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return Profil();
    }
  }

  static Future<void> sauvegarderProfil(Profil p) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kProfil, jsonEncode(p.toJson()));
  }

  static Future<Reglages> chargerReglages() async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_kReglages);
    if (raw == null) return Reglages();
    try {
      return Reglages.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return Reglages();
    }
  }

  static Future<void> sauvegarderReglages(Reglages r) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString(_kReglages, jsonEncode(r.toJson()));
  }
}

class Generateur {
  /// Génération simulée, 100 % locale : produit un récit structuré à partir
  /// de la configuration (titre, genre, mots-clés, synopsis, héros).
  static List<PageLivre> simuler(ConfigLivre cfg) {
    final kws = cfg.motsCles
        .split(RegExp(r"[,\s]+"))
        .where((k) => k.length > 2)
        .toList();
    String kw(int i) => kws.isEmpty ? "l'inconnu" : kws[i % kws.length];
    final hero = cfg.hero;
    final syn = cfg.synopsis.isNotEmpty ? cfg.synopsis : cfg.titre;

    final gabarits = <String Function()>[
      () =>
          "Tout commençait comme une journée ordinaire pour $hero. Mais au détour d'un chemin, quelque chose changea : $syn",
      () =>
          "L'air était lourd, chargé d'une attente que personne ne savait nommer. Au loin, ${kw(0)} se dessinait à l'horizon.",
      () =>
          "$hero avança d'un pas qu'il voulait assuré. Rien dans le récit de ${syn.toLowerCase()} n'avait annoncé cela.",
      () => "Un bruit. Puis un silence trop long. ${kw(1)} était là, plus proche que prévu.",
      () =>
          "« Tu crois vraiment que c'est fini ? » murmura une voix. $hero ne répondit pas. Le monde semblait respirer au rythme de ${kw(2)}.",
      () => "La nuit tomba comme un rideau. Chaque ombre cachait un fragment de ${kw(3)}.",
      () =>
          "$hero comprit alors que le plus dur restait à venir. Le fil de l'histoire allait se nouer autrement.",
      () => "Une rencontre inattendue changea la donne. Un allié ? Un piège ?",
    ];

    final n = cfg.nbPages.clamp(4, 60).toInt();
    final pages = <PageLivre>[];
    for (var i = 0; i < n; i++) {
      pages.add(PageLivre(texte: gabarits[i % gabarits.length]()));
    }
    if (cfg.interactif) {
      for (var i = 2; i < n - 1; i += 3) {
        final a = (i + 1).clamp(0, n - 1).toInt();
        final b = (i + 2).clamp(0, n - 1).toInt();
        pages[i] = PageLivre(
          texte: pages[i].texte,
          choix: [
            Choix(label: "Suivre la piste de ${kw(i)}", vers: a),
            Choix(label: "Faire demi-tour, prudence", vers: b),
            if (i % 2 == 0) Choix(label: "Écouter son instinct (risqué)", vers: b),
          ],
        );
      }
    }
    pages[n - 1] = PageLivre(
      texte: cfg.interactif
          ? "Et $hero ferma le livre de cette aventure, le cœur encore brûlant de ${kw(0)}. Le reste, chacun l'imagine. Fin — « ${cfg.titre} », $n pages."
          : "Ainsi s'acheva « ${cfg.titre} ». $hero s'éloigna, portant avec ${kw(0)} une histoire dont on reparlera longtemps. Fin.",
      fin: true,
    );
    return pages;
  }

  /// Génération réelle via l'API Mistral (BYOK). Lève une exception en cas
  /// d'échec ; l'appelant replie alors sur [simuler].
  static Future<List<PageLivre>> apiMistral(
    ConfigLivre cfg,
    String model,
    String apiKey,
  ) async {
    final prompt =
        "Tu es un auteur. Écris un livre de ${cfg.nbPages} pages en français.\n"
        "Genre: ${cfg.genre}. Style: ${cfg.style}. Titre: \"${cfg.titre}\".\n"
        "Mots-clés à tisser dans l'histoire: ${cfg.motsCles.isNotEmpty ? cfg.motsCles : 'libres'}.\n"
        "Synopsis souhaité: ${cfg.synopsis.isNotEmpty ? cfg.synopsis : 'libre'}.\n"
        "Héros nommé(e) \"${cfg.hero}\". "
        "${cfg.interactif ? "Livre INTERACTIF : environ 1 page sur 3 se termine par 2 ou 3 choix, chacun pointe vers l'index (base 1) d'une page suivante (champ \"vers\")." : "Livre linéaire : chaque page mène à la suivante."}\n"
        "Chaque page fait 80 à 140 mots. La dernière page a \"fin\": true.\n"
        "Réponds UNIQUEMENT avec un JSON valide de la forme:\n"
        "{\"pages\":[{\"texte\":\"...\",\"choix\":[{\"label\":\"...\",\"vers\":2}],\"fin\":false}]}";

    final res = await http.post(
      Uri.parse("https://api.mistral.ai/v1/chat/completions"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $apiKey",
      },
      body: jsonEncode({
        "model": model,
        "messages": [
          {"role": "user", "content": prompt}
        ],
        "temperature": 0.8,
        "response_format": {"type": "json_object"},
      }),
    );
    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}");
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final content =
        data["choices"]?[0]?["message"]?["content"];
    // Leçon Azimiam v0.8.6 : les modèles de raisonnement renvoient une LISTE
    // de parties (thinking + text) — parser défensivement.
    final String txt;
    if (content is String) {
      txt = content;
    } else if (content is List) {
      txt = content
          .where((p) => p is Map && p["type"] == "text")
          .map((p) => (p as Map)["text"] ?? "")
          .join("\n");
    } else {
      txt = "";
    }
    final m = RegExp(r"\{[\s\S]*\}").firstMatch(txt);
    if (m == null) throw Exception("JSON introuvable dans la réponse");
    final parsed = jsonDecode(m[0]!) as Map<String, dynamic>;
    final rawPages = (parsed["pages"] as List?) ?? const [];
    if (rawPages.isEmpty) throw Exception("Aucune page reçue");
    final pages = rawPages.map((p) {
      final j = p as Map<String, dynamic>;
      final choix = ((j["choix"] as List?) ?? [])
          .where((c) => c is Map && c["vers"] is num)
          .map(
            (c) => Choix(
              label: (c as Map)["label"]?.toString() ?? "Continuer",
              // l'API renvoie des index base 1 -> base 0, bornés
              vers: (((c["vers"] as num).toInt()) - 1).clamp(0, rawPages.length - 1).toInt(),
            ),
          )
          .toList();
      return PageLivre(
        texte: j["texte"]?.toString() ?? "",
        choix: choix,
        fin: j["fin"] == true,
      );
    }).toList();
    pages[pages.length - 1] = PageLivre(
      texte: pages.last.texte,
      choix: pages.last.choix,
      fin: true,
    );
    return pages;
  }
}
