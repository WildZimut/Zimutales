/// Persistance locale (shared_preferences) + génération des livres
/// (simulée en local, ou via l'API Mistral si une clé BYOK est renseignée).
library services;

import "dart:convert";
import "dart:io";
import "dart:typed_data";

import "package:http/http.dart" as http;
import "package:path_provider/path_provider.dart";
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

  /* ----- Bande dessinée : images modèles + planches ----- */

  static const _kModelesBd = "zimutales_modeles_bd";
  static const _kAgentsImages = "zimutales_agents_images";

  /// Images modèles (data URL base64) fournies par l'utilisateur pour
  /// guider le style graphique des planches.
  static Future<List<String>> chargerModelesBd() async {
    final sp = await SharedPreferences.getInstance();
    return sp.getStringList(_kModelesBd) ?? <String>[];
  }

  static Future<void> sauvegarderModelesBd(List<String> modeles) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setStringList(_kModelesBd, modeles);
  }

  /// Un agent « génération d'images » est créé une seule fois par modèle.
  static Future<String?> chargerAgentImages(String model) async {
    final sp = await SharedPreferences.getInstance();
    final raw = sp.getString(_kAgentsImages);
    if (raw == null || raw.isEmpty) return null;
    try {
      final carte = jsonDecode(raw) as Map<String, dynamic>;
      return carte[model] as String?;
    } catch (_) {
      return null;
    }
  }

  static Future<void> sauvegarderAgentImages(String model, String agentId) async {
    final sp = await SharedPreferences.getInstance();
    Map<String, dynamic> carte = {};
    final raw = sp.getString(_kAgentsImages);
    if (raw != null && raw.isNotEmpty) {
      try {
        carte = jsonDecode(raw) as Map<String, dynamic>;
      } catch (_) {
        carte = {};
      }
    }
    carte[model] = agentId;
    await sp.setString(_kAgentsImages, jsonEncode(carte));
  }

  /// Écrit la planche sur le disque et renvoie son chemin, stocké dans
  /// [PageLivre.illustration] : le JSON du livre reste léger.
  static Future<String> enregistrerIllustration(
    String livreId,
    int page,
    Uint8List octets,
  ) async {
    final base = await getApplicationDocumentsDirectory();
    final dossier = Directory("${base.path}/illustrations");
    if (!await dossier.exists()) await dossier.create(recursive: true);
    final fichier = File("${dossier.path}/$livreId-$page.png");
    await fichier.writeAsBytes(octets, flush: true);
    return fichier.path;
  }
}

/// Octets d'une image enregistrée en data URL (`data:image/png;base64,…`).
Uint8List octetsDepuisDataUrl(String dataUrl) {
  final virgule = dataUrl.indexOf(",");
  final b64 = virgule >= 0 ? dataUrl.substring(virgule + 1) : dataUrl;
  try {
    return base64Decode(b64);
  } catch (_) {
    return Uint8List(0);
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

  /// Génération réelle via l'API Mistral (BYOK), par lots de pages pour
  /// atteindre le nombre de pages demandé (un appel unique renvoie souvent
  /// moins de pages que demandé). Lève une exception en cas d'échec ;
  /// l'appelant replie alors sur [simuler].
  static Future<List<PageLivre>> apiMistral(
    ConfigLivre cfg,
    String model,
    String apiKey,
  ) async {
    const tailleLot = 8;
    final cible = cfg.nbPages.clamp(4, 60).toInt();
    final pages = <PageLivre>[];
    final maxTentatives = (cible / tailleLot).ceil() + 2;
    var tentative = 0;
    while (pages.length < cible && tentative < maxTentatives) {
      tentative++;
      final restant = cible - pages.length;
      final lot = restant < tailleLot ? restant : tailleLot;
      final pageDebut = pages.length + 1;
      final pageFin = pages.length + lot;
      final extrait = pages.isEmpty
          ? null
          : pages.last.texte.length > 400
              ? pages.last.texte.substring(pages.last.texte.length - 400)
              : pages.last.texte;
      final lotPages = await _appelerLot(
        cfg, model, apiKey, lot, pageDebut, pageFin, cible, extrait,
      );
      if (lotPages.isEmpty) break;
      pages.addAll(lotPages);
    }
    if (pages.isEmpty) throw Exception("Aucune page reçue");
    final out = pages.take(cible).toList();
    // Dernière page = fin, sans choix (les choix d'un livre standard sont
    // de toute façon supprimés dans _appelerLot).
    out[out.length - 1] = PageLivre(texte: out.last.texte, fin: true);
    return out;
  }

  /// Un appel API = un lot de [nb] pages. [pageDebut]/[pageFin] sont des
  /// numéros absolus (base 1) dans le livre de [total] pages ; [extraitFin]
  /// est la fin du texte déjà généré (null pour le premier lot).
  static Future<List<PageLivre>> _appelerLot(
    ConfigLivre cfg,
    String model,
    String apiKey,
    int nb,
    int pageDebut,
    int pageFin,
    int total,
    String? extraitFin,
  ) async {
    final prompt = StringBuffer()
      ..write("Tu es un auteur. Livre en français : « ${cfg.titre} » ")
      ..write("(genre : ${cfg.genre}, style : ${cfg.style}).\n")
      ..write("Mots-clés à tisser dans l'histoire : ")
      ..write(cfg.motsCles.isNotEmpty ? cfg.motsCles : "libres")
      ..write(". Synopsis : ")
      ..write(cfg.synopsis.isNotEmpty ? cfg.synopsis : "libre")
      ..write(".\nHéros nommé(e) « ${cfg.hero} ».\n");
    if (extraitFin == null) {
      prompt.write(
        "Écris les pages $pageDebut à $pageFin (le livre fera $total pages au total).\n",
      );
    } else {
      prompt.write(
        "Le livre compte déjà ${pageDebut - 1} pages. Fin de la dernière page générée : « $extraitFin ».\n",
      );
      prompt.write(
        "Continue l'histoire SANS répéter : écris les pages $pageDebut à $pageFin (total prévu : $total pages).\n",
      );
    }
    prompt.write(cfg.interactif
        ? "Livre INTERACTIF : environ 1 page sur 3 se termine par 2 ou 3 choix (champ \"choix\"), chacun avec un champ \"vers\" = numéro ABSOLU (base 1) de la page cible, entre 1 et $total.\n"
        : "Livre LINÉAIRE (standard) : aucun champ \"choix\" dans le JSON, chaque page mène à la suivante.\n");
    if (cfg.bd) {
      prompt.write(
        "BANDE DESSINÉE : chaque page est une planche d'une seule case. "
        "Le texte de la page = une didascalie de décor entre parenthèses, "
        "puis 2 à 4 répliques courtes au format « NOM : réplique ». "
        "40 à 80 mots, pas de longue description (l'image montre le décor).\n",
      );
    } else {
      prompt.write("Chaque page fait 80 à 140 mots.\n");
    }
    if (pageFin >= total) {
      prompt.write("La page $total doit avoir \"fin\": true.\n");
    }
    prompt.write(
      "Réponds UNIQUEMENT avec un JSON valide de la forme :\n"
      "{\"pages\":[{\"texte\":\"...\",\"choix\":[{\"label\":\"...\",\"vers\":2}],\"fin\":false}]}",
    );

    final res = await http.post(
      Uri.parse("https://api.mistral.ai/v1/chat/completions"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $apiKey",
      },
      body: jsonEncode({
        "model": model,
        "messages": [
          {"role": "user", "content": prompt.toString()}
        ],
        "temperature": 0.8,
        "response_format": {"type": "json_object"},
      }),
    );
    if (res.statusCode != 200) {
      throw Exception("HTTP ${res.statusCode}");
    }
    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final txt = _texteReponse(data);
    final m = RegExp(r"\{[\s\S]*\}").firstMatch(txt);
    if (m == null) throw Exception("JSON introuvable dans la réponse");
    final parsed = jsonDecode(m[0]!) as Map<String, dynamic>;
    final rawPages = (parsed["pages"] as List?) ?? const [];
    return rawPages.map((p) {
      final j = p as Map<String, dynamic>;
      // Livre standard : on ignore tout choix renvoyé malgré tout par le
      // modèle, pour ne jamais créer de livre interactif par erreur.
      final choix = cfg.interactif
          ? ((j["choix"] as List?) ?? [])
                .where((c) => c is Map && c["vers"] is num)
                .map(
                  (c) => Choix(
                    label: (c as Map)["label"]?.toString() ?? "Continuer",
                    // numéros absolus base 1 -> base 0, bornés au livre entier
                    vers:
                        (((c["vers"] as num).toInt()) - 1).clamp(0, total - 1).toInt(),
                  ),
                )
                .toList()
          : const <Choix>[];
      return PageLivre(
        texte: j["texte"]?.toString() ?? "",
        choix: choix,
        fin: j["fin"] == true && pageFin >= total,
      );
    }).toList();
  }

  /// Texte d'une réponse Chat Completions, en tolérant les réponses découpées
  /// en parties (thinking + text) des modèles de raisonnement.
  static String _texteReponse(Map<String, dynamic> data) {
    final content = data["choices"]?[0]?["message"]?["content"];
    if (content is String) return content;
    if (content is List) {
      return content
          .where((p) => p is Map && p["type"] == "text")
          .map((p) => (p as Map)["text"] ?? "")
          .join("\n");
    }
    return "";
  }

  /* ---------- Bande dessinée : planches illustrées ---------- */

  static const String consignesAgentImages =
      "Tu es illustrateur de bande dessinée. À chaque demande, génère une "
      "unique illustration (une seule case), sans texte, bulle ni logo, "
      "lisible sur l'écran d'un téléphone.";

  /// Prompt d'une planche : une case, sans texte (les répliques restent dans
  /// la page, les modèles d'image écrivant mal les lettres).
  static String promptIllustration({
    required String titre,
    required String hero,
    required int page,
    required int total,
    required String scene,
    String? consigneStyle,
  }) {
    final demande = consigneStyle?.trim() ?? "";
    final style = demande.isEmpty
        ? "Style libre : choisis un style graphique de bande dessinée cohérent, "
            "adapté au genre et au ton du livre."
        : "Respecte ce style graphique : $demande";
    return "Illustration de bande dessinée pour « $titre ».\n"
        "Planche $page sur $total : une seule case, cadrage lisible sur un téléphone.\n"
        "$style\n"
        "Personnage principal : $hero.\n"
        "Scène à illustrer : ${scene.trim()}\n"
        "Contraintes : aucun texte, aucune bulle, aucun logo dans l'image.";
  }

  /// Consigne demandée au modèle de vision à partir des images modèles.
  static String promptStyleBd(int nbModeles) =>
      "Ces $nbModeles image(s) servent de modèles graphiques pour une bande dessinée. "
      "Décris leur style en une consigne courte et concrète, réutilisable par un "
      "générateur d'images : trait, encrage, palette, lumière, textures, époque, ambiance. "
      "Réponds en français, 6 lignes maximum, sans préambule.";

  static Map<String, String> _entetes(String apiKey) => {
        "Content-Type": "application/json",
        "Authorization": "Bearer $apiKey",
      };

  /// Agent Mistral doté de l'outil de génération d'images, créé une seule fois
  /// par modèle puis réutilisé (identifiant mis en cache sur l'appareil).
  static Future<String> agentImages(String model, String apiKey) async {
    final cache = await Stockage.chargerAgentImages(model);
    if (cache != null && cache.isNotEmpty) return cache;
    final res = await http.post(
      Uri.parse("https://api.mistral.ai/v1/agents"),
      headers: _entetes(apiKey),
      body: jsonEncode({
        "model": model,
        "name": "Zimutales illustrateur",
        "description": "Génère les planches d'une bande dessinée.",
        "instructions": consignesAgentImages,
        "tools": [
          {"type": "image_generation"}
        ],
      }),
    );
    if (res.statusCode != 200) throw Exception("Agent HTTP ${res.statusCode}");
    final id = (jsonDecode(res.body) as Map<String, dynamic>)["id"];
    if (id is! String) throw Exception("Agent sans identifiant");
    await Stockage.sauvegarderAgentImages(model, id);
    return id;
  }

  /// Style graphique déduit des images modèles par le modèle de vision.
  static Future<String?> consigneStyleBd(
    List<String> modeles,
    String model,
    String apiKey,
  ) async {
    if (modeles.isEmpty) return null;
    final contenu = <Map<String, dynamic>>[
      {"type": "text", "text": promptStyleBd(modeles.length)},
      for (final m in modeles) {"type": "image_url", "image_url": m},
    ];
    final res = await http.post(
      Uri.parse("https://api.mistral.ai/v1/chat/completions"),
      headers: _entetes(apiKey),
      body: jsonEncode({
        "model": model,
        "messages": [
          {"role": "user", "content": contenu}
        ],
        "temperature": 0.2,
      }),
    );
    if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");
    final txt =
        _texteReponse(jsonDecode(res.body) as Map<String, dynamic>).trim();
    return txt.isEmpty ? null : txt;
  }

  /// Une planche : conversation avec l'agent « images », puis téléchargement
  /// du fichier généré. Renvoie null si l'agent n'a produit aucune image.
  static Future<Uint8List?> illustration(
    String agentId,
    String prompt,
    String apiKey,
  ) async {
    final res = await http.post(
      Uri.parse("https://api.mistral.ai/v1/conversations"),
      headers: _entetes(apiKey),
      body: jsonEncode({"inputs": prompt, "agent_id": agentId, "stream": false}),
    );
    if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");
    final fileId = _fileIdImage(jsonDecode(res.body) as Map<String, dynamic>);
    if (fileId == null) return null;
    final fichier = await http.get(
      Uri.parse("https://api.mistral.ai/v1/files/$fileId/content"),
      headers: {"Authorization": "Bearer $apiKey"},
    );
    if (fichier.statusCode != 200) throw Exception("HTTP ${fichier.statusCode}");
    return fichier.bodyBytes;
  }

  static String? _fileIdImage(Map<String, dynamic> reponse) {
    final outputs = (reponse["outputs"] as List?) ?? const [];
    for (final o in outputs) {
      if (o is! Map) continue;
      if (o["type"] != "message.output") continue;
      final contenu = o["content"];
      if (contenu is! List) continue;
      for (final c in contenu) {
        if (c is Map && c["type"] == "tool_file" && c["file_id"] is String) {
          return c["file_id"] as String;
        }
      }
    }
    return null;
  }
}
