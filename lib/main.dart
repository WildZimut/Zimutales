/// Zimutales — liseuse Android de livres générés par IA (WildZimut).
library main;

import "dart:convert";
import "dart:io";

import "package:flutter/material.dart";
import "package:image_picker/image_picker.dart";

import "models.dart";
import "services.dart";

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ZimutalesApp());
}

/* ---------- Thèmes de lecture (confort visuel) ---------- */

const _couleurs = {
  // fond = "couverture" autour de la page dans le lecteur ; page = la feuille
  ThemeLecture.blanc: (fond: Color(0xFFE7E0D2), page: Color(0xFFFDFAF2), bg: Color(0xFFF6F1E7), txt: Color(0xFF2E2A24), sub: Color(0xFF7A7264), carte: Color(0xFFFFFFFF), accent: Color(0xFFA66A3F)),
  ThemeLecture.sepia: (fond: Color(0xFFD9C7A4), page: Color(0xFFF7ECD3), bg: Color(0xFFEFE2C4), txt: Color(0xFF453522), sub: Color(0xFF8A7452), carte: Color(0xFFEADBBA), accent: Color(0xFF96591F)),
  ThemeLecture.gris: (fond: Color(0xFFB8B6AE), page: Color(0xFFE6E4DD), bg: Color(0xFFD5D3CB), txt: Color(0xFF2B2A26), sub: Color(0xFF6E6C64), carte: Color(0xFFDFDDD6), accent: Color(0xFF54524B)),
  ThemeLecture.noir: (fond: Color(0xFF000000), page: Color(0xFF191510), bg: Color(0xFF12100C), txt: Color(0xFFD8CFBE), sub: Color(0xFF8A8172), carte: Color(0xFF211D17), accent: Color(0xFFD9A86C)),
};

ThemeData themeLecture(ThemeLecture t) {
  final c = _couleurs[t]!;
  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme(
      brightness: t == ThemeLecture.noir ? Brightness.dark : Brightness.light,
      primary: c.accent,
      onPrimary: Colors.white,
      secondary: c.accent,
      onSecondary: Colors.white,
      surface: c.carte,
      onSurface: c.txt,
      error: const Color(0xFFB04F4F),
      onError: Colors.white,
      outline: c.sub,
    ),
    textTheme: TextTheme(
      bodyMedium: TextStyle(color: c.txt),
      bodyLarge: TextStyle(color: c.txt),
      titleLarge: TextStyle(color: c.txt, fontWeight: FontWeight.bold),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.carte,
      labelStyle: TextStyle(color: c.sub),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
    ),
    sliderTheme: SliderThemeData(activeTrackColor: c.accent, thumbColor: c.accent),
    switchTheme: SwitchThemeData(thumbColor: WidgetStateProperty.all(Colors.white)),
  );
}

/* ---------- Application ---------- */

class ZimutalesApp extends StatefulWidget {
  const ZimutalesApp({super.key});

  @override
  State<ZimutalesApp> createState() => _ZimutalesAppState();
}

class _ZimutalesAppState extends State<ZimutalesApp> {
  Reglages reglages = Reglages();
  Profil profil = Profil();
  List<Livre> livres = [];
  bool charge = false;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    reglages = await Stockage.chargerReglages();
    profil = await Stockage.chargerProfil();
    livres = await Stockage.chargerLivres();
    if (mounted) setState(() => charge = true);
  }

  void majReglages(Reglages r) {
    setState(() => reglages = r);
    Stockage.sauvegarderReglages(r);
  }

  void majProfil(Profil p) {
    setState(() => profil = p);
    Stockage.sauvegarderProfil(p);
  }

  void majLivres(List<Livre> l) {
    setState(() => livres = l);
    Stockage.sauvegarderLivres(l);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Zimutales",
      debugShowCheckedModeBanner: false,
      theme: themeLecture(reglages.theme),
      home: !charge
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : BibliothequeScreen(
              reglages: reglages,
              profil: profil,
              livres: livres,
              onReglages: majReglages,
              onProfil: majProfil,
              onLivres: majLivres,
            ),
    );
  }
}

/* ---------- Bibliothèque ---------- */

class BibliothequeScreen extends StatelessWidget {
  final Reglages reglages;
  final Profil profil;
  final List<Livre> livres;
  final void Function(Reglages) onReglages;
  final void Function(Profil) onProfil;
  final void Function(List<Livre>) onLivres;

  const BibliothequeScreen({
    super.key,
    required this.reglages,
    required this.profil,
    required this.livres,
    required this.onReglages,
    required this.onProfil,
    required this.onLivres,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text("Ma bibliothèque"),
        backgroundColor: cs.surface,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ReglagesScreen(
                  reglages: reglages,
                  profil: profil,
                  livres: livres,
                  onReglages: onReglages,
                  onProfil: onProfil,
                  onLivres: onLivres,
                ),
              ),
            ),
          ),
        ],
      ),
      body: livres.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_outlined, size: 48, color: cs.outline),
                    const SizedBox(height: 12),
                    const Text("Bibliothèque vide", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                      "Créez votre premier livre généré par IA avec le bouton +",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: cs.outline, fontSize: 13),
                    ),
                  ],
                ),
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: livres.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final l = livres[i];
                final pct = l.pages.isEmpty ? 0 : (l.progression / (l.pages.length - 1)).clamp(0, 1);
                return Dismissible(
                  key: Key(l.id),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    color: cs.error,
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    child: const Icon(Icons.delete_outline, color: Colors.white),
                  ),
                  onDismissed: (_) => onLivres(livres.where((b) => b.id != l.id).toList()),
                  child: Card(
                    color: cs.surface,
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: cs.primary,
                        child: const Icon(Icons.menu_book, color: Colors.white),
                      ),
                      title: Text(l.titre, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${l.genre} · ${l.pages.length} p. · ${l.interactif ? 'Interactif' : 'Standard'}${l.style == styleBandeDessinee ? ' · BD' : ''}",
                            style: TextStyle(color: cs.outline, fontSize: 12),
                          ),
                          if (pct > 0) ...[
                            const SizedBox(height: 6),
                            LinearProgressIndicator(value: pct.toDouble(), minHeight: 4),
                          ],
                        ],
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LecteurScreen(
                            livre: l,
                            reglages: reglages,
                            onReglages: onReglages,
                            onProgression: (idx) {
                              l.progression = idx;
                              onLivres(List.of(livres));
                            },
                          ),
                        ),
                      ).then((_) => onLivres(List.of(livres))),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => CreationScreen(
              reglages: reglages,
              profil: profil,
              onLivreCree: (livre) {
                onLivres([livre, ...livres]);
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LecteurScreen(
                      livre: livre,
                      reglages: reglages,
                      onReglages: onReglages,
                      onProgression: (_) {},
                    ),
                  ),
                );
              },
            ),
          ),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

/* ---------- Création d'un livre ---------- */

/// Liste de modèles complétée par la valeur enregistrée quand celle-ci n'y
/// figure plus (modèle retiré depuis) : le menu reste toujours cohérent.
List<ModeleMistral> _modelesAvecValeur(List<ModeleMistral> liste, String valeur) =>
    liste.any((m) => m.id == valeur) ? liste : [ModeleMistral(valeur, valeur), ...liste];

class CreationScreen extends StatefulWidget {
  final Reglages reglages;
  final Profil profil;
  final void Function(Livre) onLivreCree;

  const CreationScreen({
    super.key,
    required this.reglages,
    required this.profil,
    required this.onLivreCree,
  });

  @override
  State<CreationScreen> createState() => _CreationScreenState();
}

class _CreationScreenState extends State<CreationScreen> {
  final _titre = TextEditingController();
  final _motsCles = TextEditingController();
  final _synopsis = TextEditingController();
  String genre = genresLivre.first;
  String style = stylesLivre.first;
  bool interactif = true;
  late double nbPages;
  bool styleLibre = true; // BD : l'IA choisit le style graphique
  List<String> modelesBd = []; // images modèles, en data URL base64

  /// Une illustration par page : la bande dessinée reste plafonnée à 30 pages.
  static const int plafondBd = 30;

  bool get _bd => style == styleBandeDessinee;

  int get _maxPages => _bd
      ? (widget.reglages.maxPages < plafondBd ? widget.reglages.maxPages : plafondBd)
      : widget.reglages.maxPages;

  @override
  void initState() {
    super.initState();
    nbPages = (widget.reglages.maxPages / 2).clamp(4, widget.reglages.maxPages).toDouble();
    _chargerModeles();
  }

  Future<void> _chargerModeles() async {
    final modeles = await Stockage.chargerModelesBd();
    if (!mounted) return;
    setState(() => modelesBd = modeles);
  }

  Future<void> _ajouterModeles() async {
    try {
      final choix = await ImagePicker().pickMultiImage(maxWidth: 1600, imageQuality: 85);
      if (choix.isEmpty) return;
      final ajouts = <String>[];
      for (final f in choix) {
        final octets = await f.readAsBytes();
        final mime = f.name.toLowerCase().endsWith(".png") ? "image/png" : "image/jpeg";
        ajouts.add("data:$mime;base64,${base64Encode(octets)}");
      }
      final total = [...modelesBd, ...ajouts].take(3).toList();
      await Stockage.sauvegarderModelesBd(total);
      if (!mounted) return;
      setState(() {
        modelesBd = total;
        styleLibre = false;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible de lire ces images.")),
      );
    }
  }

  Future<void> _retirerModele(int i) async {
    final total = List<String>.from(modelesBd)..removeAt(i);
    await Stockage.sauvegarderModelesBd(total);
    if (!mounted) return;
    setState(() => modelesBd = total);
  }

  @override
  void dispose() {
    _titre.dispose();
    _motsCles.dispose();
    _synopsis.dispose();
    super.dispose();
  }

  Future<void> _generer() async {
    final cfg = ConfigLivre(
      titre: _titre.text.trim(),
      genre: genre,
      style: style,
      motsCles: _motsCles.text.trim(),
      synopsis: _synopsis.text.trim(),
      interactif: interactif,
      nbPages: nbPages.round(),
      hero: widget.profil.etreHero && widget.profil.nom.isNotEmpty
          ? widget.profil.nom
          : "le héros",
      styleLibre: styleLibre,
    );
    final livreId = DateTime.now().millisecondsSinceEpoch.toString();
    final pages = await Navigator.push<List<PageLivre>>(
      context,
      MaterialPageRoute(
        builder: (_) => GenerationScreen(
          cfg: cfg,
          reglages: widget.reglages,
          livreId: livreId,
          modelesBd: _bd && !styleLibre ? modelesBd : const [],
        ),
      ),
    );
    if (pages == null || !mounted) return;
    final livre = Livre(
      id: livreId,
      titre: cfg.titre,
      genre: cfg.genre,
      style: cfg.style,
      motsCles: cfg.motsCles,
      synopsis: cfg.synopsis,
      interactif: cfg.interactif,
      hero: cfg.hero,
      createdAt: DateTime.now().millisecondsSinceEpoch,
      pages: pages,
    );
    widget.onLivreCree(livre);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hero = widget.profil.etreHero && widget.profil.nom.isNotEmpty
        ? widget.profil.nom
        : "le héros";
    return Scaffold(
      appBar: AppBar(title: const Text("Nouveau livre"), backgroundColor: cs.surface),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
          TextField(
            controller: _titre,
            decoration: const InputDecoration(labelText: "Titre"),
          ),
          const SizedBox(height: 14),
          Text("Type de livre", style: TextStyle(color: cs.outline, fontSize: 12, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text("Standard"), icon: Icon(Icons.chrome_reader_mode_outlined)),
              ButtonSegment(value: true, label: Text("Interactif"), icon: Icon(Icons.alt_route)),
            ],
            selected: {interactif},
            onSelectionChanged: (s) => setState(() => interactif = s.first),
          ),
          const SizedBox(height: 14),
          Row(children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: genre,
                isExpanded: true,
                decoration: const InputDecoration(labelText: "Genre"),
                items: genresLivre.map((g) => DropdownMenuItem(value: g, child: Text(g, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) => setState(() => genre = v!),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: style,
                isExpanded: true,
                decoration: const InputDecoration(labelText: "Style"),
                items: stylesLivre.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                onChanged: (v) => setState(() {
                  style = v!;
                  if (nbPages > _maxPages.toDouble()) nbPages = _maxPages.toDouble();
                }),
              ),
            ),
          ]),
          if (_bd) ...[
            const SizedBox(height: 14),
            Card(
              color: cs.surface,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text("Illustrations de la bande dessinée",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(
                    "Une image par page, générée par l'IA Mistral (clé API requise).",
                    style: TextStyle(color: cs.outline, fontSize: 12),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: true, label: Text("IA libre"), icon: Icon(Icons.auto_awesome)),
                      ButtonSegment(value: false, label: Text("Mes modèles"), icon: Icon(Icons.image_outlined)),
                    ],
                    selected: {styleLibre},
                    onSelectionChanged: (s) => setState(() => styleLibre = s.first),
                  ),
                  if (styleLibre)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        "L'IA choisit un style graphique cohérent avec le genre et le ton du livre.",
                        style: TextStyle(color: cs.outline, fontSize: 12),
                      ),
                    )
                  else ...[
                    const SizedBox(height: 10),
                    if (modelesBd.isEmpty)
                      Text(
                        "Ajoutez 1 à 3 images modèles : leur style guidera toutes les planches.",
                        style: TextStyle(color: cs.outline, fontSize: 12),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (var i = 0; i < modelesBd.length; i++)
                            Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: Image.memory(
                                    octetsDepuisDataUrl(modelesBd[i]),
                                    width: 84,
                                    height: 84,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  top: 0,
                                  child: GestureDetector(
                                    onTap: () => _retirerModele(i),
                                    child: Container(
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, size: 16, color: Colors.white),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _ajouterModeles,
                      icon: const Icon(Icons.add_photo_alternate_outlined),
                      label: Text(modelesBd.isEmpty ? "Choisir des images modèles" : "Ajouter des images"),
                    ),
                  ],
                ]),
              ),
            ),
          ],
          const SizedBox(height: 14),
          TextField(
            controller: _motsCles,
            decoration: const InputDecoration(labelText: "Mots-clés", hintText: "phare, tempête, secret de famille…"),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _synopsis,
            maxLines: 3,
            decoration: const InputDecoration(labelText: "Synopsis / pitch (optionnel)"),
          ),
          const SizedBox(height: 14),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text("Nombre de pages", style: TextStyle(color: cs.outline, fontSize: 12, fontWeight: FontWeight.bold)),
            Text("${nbPages.round()}", style: const TextStyle(fontWeight: FontWeight.bold)),
          ]),
          Slider(
            min: 4,
            max: _maxPages.toDouble(),
            divisions: _maxPages - 4,
            value: nbPages.clamp(4, _maxPages).toDouble(),
            label: "${nbPages.round()}",
            onChanged: (v) => setState(() => nbPages = v),
          ),
          Text(
            _bd
                ? "Plafond de $plafondBd pages pour la bande dessinée (une illustration par page)."
                : "Le héros sera « $hero » (réglage du profil).",
            style: TextStyle(color: cs.outline, fontSize: 12),
          ),
          if (_bd)
            Text(
              "Le héros sera « $hero » (réglage du profil).",
              style: TextStyle(color: cs.outline, fontSize: 12),
            ),
              const SizedBox(height: 20),
            ],
          ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _titre.text.trim().length > 1 ? _generer : null,
                icon: const Icon(Icons.auto_awesome),
                label: const Text("Générer avec l'IA"),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/* ---------- Génération (progress + repli) ---------- */

class GenerationScreen extends StatefulWidget {
  final ConfigLivre cfg;
  final Reglages reglages;
  final String livreId;
  final List<String> modelesBd;

  const GenerationScreen({
    super.key,
    required this.cfg,
    required this.reglages,
    required this.livreId,
    this.modelesBd = const [],
  });

  @override
  State<GenerationScreen> createState() => _GenerationScreenState();
}

class _GenerationScreenState extends State<GenerationScreen> {
  double progress = 0.05;
  String? erreur;
  String etape = "Préparation";

  bool get _api => widget.reglages.useApi && widget.reglages.apiKey.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _lancer();
  }

  Future<void> _lancer() async {
    final cle = widget.reglages.apiKey;
    setState(() {
      erreur = null;
      etape = "Écriture de l'histoire";
      progress = 0.15;
    });
    List<PageLivre>? pages;
    if (_api) {
      try {
        pages = await Generateur.apiMistral(widget.cfg, widget.reglages.apiModel, cle);
      } catch (e) {
        erreur = e.toString();
      }
    }
    pages ??= Generateur.simuler(widget.cfg);
    if (widget.cfg.bd) await _illustrer(pages, cle);
    if (!mounted) return;
    setState(() {
      progress = 1.0;
      etape = "Terminé";
    });
    await Future.delayed(const Duration(milliseconds: 400));
    if (mounted) Navigator.pop(context, pages);
  }

  /// Une planche par page, séquentiellement pour afficher la progression.
  /// On s'arrête après 3 échecs consécutifs (quota, modèle indisponible).
  Future<void> _illustrer(List<PageLivre> pages, String cle) async {
    if (!_api) return;
    String? consigne;
    if (!widget.cfg.styleLibre && widget.modelesBd.isNotEmpty) {
      if (mounted) setState(() => etape = "Analyse des images modèles");
      try {
        consigne = await Generateur.consigneStyleBd(
          widget.modelesBd,
          widget.reglages.apiModel,
          cle,
        );
      } catch (_) {
        consigne = null;
      }
    }
    String? agentId;
    try {
      agentId = await Generateur.agentImages(widget.reglages.apiModelImage, cle);
    } catch (_) {
      agentId = null;
    }
    if (agentId == null) return;
    var echecs = 0;
    for (var i = 0; i < pages.length; i++) {
      if (echecs >= 3 || !mounted) break;
      setState(() {
        etape = "Illustration ${i + 1} / ${pages.length}";
        progress = (i + 1) / pages.length;
      });
      try {
        final octets = await Generateur.illustration(
          agentId,
          Generateur.promptIllustration(
            titre: widget.cfg.titre,
            hero: widget.cfg.hero,
            page: i + 1,
            total: pages.length,
            scene: pages[i].texte,
            consigneStyle: consigne,
          ),
          cle,
        );
        if (octets == null) {
          echecs++;
          continue;
        }
        final chemin = await Stockage.enregistrerIllustration(widget.livreId, i, octets);
        pages[i] = pages[i].avecIllustration(chemin);
        echecs = 0;
      } catch (_) {
        echecs++;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text("Génération"), backgroundColor: cs.surface),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text("« ${widget.cfg.titre} »", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 6),
              Text(
                _api
                    ? "API Mistral · ${widget.cfg.bd ? '${widget.reglages.apiModelImage} (images)' : widget.reglages.apiModel}"
                    : "Génération simulée (clé API dans Réglages pour l'API réelle)",
                style: TextStyle(color: cs.outline, fontSize: 12),
              ),
              const SizedBox(height: 4),
              Text(etape, style: TextStyle(color: cs.outline, fontSize: 12)),
              const SizedBox(height: 16),
              LinearProgressIndicator(value: progress),
              if (erreur != null) ...[
                const SizedBox(height: 16),
                Text("Appel API en échec : $erreur — repli sur la génération simulée.",
                    style: TextStyle(color: cs.error, fontSize: 12), textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/* ---------- Lecteur ---------- */

class LecteurScreen extends StatefulWidget {
  final Livre livre;
  final Reglages reglages;
  final void Function(Reglages) onReglages;
  final void Function(int) onProgression;

  const LecteurScreen({
    super.key,
    required this.livre,
    required this.reglages,
    required this.onReglages,
    required this.onProgression,
  });

  @override
  State<LecteurScreen> createState() => _LecteurScreenState();
}

class _LecteurScreenState extends State<LecteurScreen> {
  late int idx;
  bool barreVisible = false;
  final List<int> historique = [];

  @override
  void initState() {
    super.initState();
    idx = widget.livre.progression.clamp(0, widget.livre.pages.length - 1).toInt();
  }

  void _aller(int n) {
    historique.add(idx);
    setState(() => idx = n.clamp(0, widget.livre.pages.length - 1).toInt());
    widget.onProgression(idx);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = _couleurs[widget.reglages.theme]!;
    final page = widget.livre.pages[idx];
    final dernier = idx == widget.livre.pages.length - 1;
    return Scaffold(
      backgroundColor: c.fond,
      appBar: AppBar(
        title: Text(widget.livre.titre, style: const TextStyle(fontSize: 16)),
        backgroundColor: cs.surface,
        actions: [
          IconButton(
            icon: const Icon(Icons.text_fields),
            onPressed: () => setState(() => barreVisible = !barreVisible),
          ),
        ],
      ),
      body: Column(
        children: [
          if (barreVisible)
            Container(
              color: cs.surface,
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Row(
                    children: ThemeLecture.values.map((t) {
                      final actif = widget.reglages.theme == t;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: _couleurs[t]!.bg,
                              side: BorderSide(color: actif ? cs.primary : Colors.transparent, width: 2),
                            ),
                            onPressed: () =>
                                widget.onReglages(widget.reglages.copyWith(theme: t)),
                            child: Text(t.name, style: TextStyle(color: _couleurs[t]!.txt, fontSize: 11)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  Row(children: [
                    Text("Taille", style: TextStyle(color: cs.outline, fontSize: 12)),
                    Expanded(
                      child: Slider(
                        min: 15,
                        max: 24,
                        divisions: 9,
                        value: widget.reglages.fontSize,
                        label: "${widget.reglages.fontSize.round()} px",
                        onChanged: (v) =>
                            widget.onReglages(widget.reglages.copyWith(fontSize: v)),
                      ),
                    ),
                    Text("${widget.reglages.fontSize.round()} px", style: TextStyle(color: cs.outline, fontSize: 12)),
                  ]),
                  Row(children: [
                    Text("Lumière", style: TextStyle(color: cs.outline, fontSize: 12)),
                    Expanded(
                      child: Slider(
                        min: 0.6,
                        max: 1.0,
                        divisions: 8,
                        value: widget.reglages.luminosite,
                        label: "${(widget.reglages.luminosite * 100).round()} %",
                        onChanged: (v) => widget.onReglages(
                          widget.reglages.copyWith(luminosite: v),
                        ),
                      ),
                    ),
                    Text("${(widget.reglages.luminosite * 100).round()} %",
                        style: TextStyle(color: cs.outline, fontSize: 12)),
                  ]),
                  if (historique.isNotEmpty)
                    TextButton.icon(
                      onPressed: () {
                        final prev = historique.removeLast();
                        setState(() => idx = prev);
                        widget.onProgression(idx);
                      },
                      icon: const Icon(Icons.undo),
                      label: const Text("Revenir au dernier choix"),
                    ),
                ],
              ),
            ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(10, 8, 10, 0),
              decoration: BoxDecoration(
                color: c.page,
                borderRadius: BorderRadius.circular(6),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 14,
                    offset: Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 18),
                      child: Column(
                        children: [
                  if (page.illustration != null) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.file(
                        File(page.illustration!),
                        width: double.infinity,
                        fit: BoxFit.fitWidth,
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ] else if (widget.livre.style == styleBandeDessinee) ...[
                    Container(
                      height: 120,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: cs.surface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        "Illustration absente (génération d'images indisponible)",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cs.outline, fontSize: 11),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Text("— ${idx + 1} / ${widget.livre.pages.length} —",
                      style: TextStyle(color: cs.outline, fontSize: 11, letterSpacing: 2)),
                  const SizedBox(height: 16),
                  Text(
                    page.texte,
                    style: TextStyle(
                      fontSize: widget.reglages.fontSize,
                      height: 1.75,
                      fontFamily: "serif",
                    ),
                  ),
                  if (page.choix.isNotEmpty && !page.fin) ...[
                    const SizedBox(height: 28),
                    Text("QUE FAITES-VOUS ?",
                        style: TextStyle(color: cs.outline, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    const SizedBox(height: 10),
                    for (var i = 0; i < page.choix.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: SizedBox(
                          width: double.infinity,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: cs.surface,
                              padding: const EdgeInsets.all(14),
                              alignment: Alignment.centerLeft,
                            ),
                            onPressed: () => _aller(page.choix[i].vers),
                            child: Text("${i + 1}. ${page.choix[i].label}"),
                          ),
                        ),
                      ),
                  ],
                  if (page.fin) ...[
                    const SizedBox(height: 32),
                    Text("FIN", style: TextStyle(color: cs.outline, letterSpacing: 6, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () {
                        historique.clear();
                        setState(() => idx = 0);
                        widget.onProgression(0);
                      },
                      child: const Text("Relire depuis le début"),
                    ),
                  ],
                        const SizedBox(height: 24),
                      ],
                    ),
                    ),
                    // Voile sombre : simule la luminosité de l'écran.
                    Positioned.fill(
                      child: IgnorePointer(
                        child: Container(
                          color: Colors.black.withOpacity(
                            (1 - widget.reglages.luminosite) * 0.55,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Container(
            color: cs.surface,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: idx > 0 ? () => _aller(idx - 1) : null,
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: (idx + 1) / widget.livre.pages.length,
                    minHeight: 4,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: (!dernier || page.choix.isNotEmpty) ? () => _aller(idx + 1) : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/* ---------- Réglages ---------- */

class ReglagesScreen extends StatefulWidget {
  final Reglages reglages;
  final Profil profil;
  final List<Livre> livres;
  final void Function(Reglages) onReglages;
  final void Function(Profil) onProfil;
  final void Function(List<Livre>) onLivres;

  const ReglagesScreen({
    super.key,
    required this.reglages,
    required this.profil,
    required this.livres,
    required this.onReglages,
    required this.onProfil,
    required this.onLivres,
  });

  @override
  State<ReglagesScreen> createState() => _ReglagesScreenState();
}

class _ReglagesScreenState extends State<ReglagesScreen> {
  late TextEditingController _nom;
  late TextEditingController _apiKey;

  @override
  void initState() {
    super.initState();
    _nom = TextEditingController(text: widget.profil.nom);
    _apiKey = TextEditingController(text: widget.reglages.apiKey);
  }

  @override
  void dispose() {
    // Leçon Azimiam : un contrôleur de champ vit dans le widget qui le possède.
    _nom.dispose();
    _apiKey.dispose();
    super.dispose();
  }

  Reglages _r({ThemeLecture? theme, double? fontSize, int? maxPages, String? apiModel, String? apiModelImage, String? apiKey, bool? useApi, double? luminosite}) {
    return widget.reglages.copyWith(
      theme: theme,
      fontSize: fontSize,
      maxPages: maxPages,
      apiModel: apiModel,
      apiModelImage: apiModelImage,
      apiKey: apiKey,
      useApi: useApi,
      luminosite: luminosite,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final r = widget.reglages;
    return Scaffold(
      appBar: AppBar(title: const Text("Réglages"), backgroundColor: cs.surface),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: cs.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Profil", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(
                  controller: _nom,
                  decoration: const InputDecoration(labelText: "Votre nom (si vous êtes le héros)"),
                  onChanged: (v) {
                    final p = Profil(nom: v, etreHero: widget.profil.etreHero);
                    widget.onProfil(p);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Être le héros / l'héroïne de mes livres"),
                  value: widget.profil.etreHero,
                  onChanged: (v) => widget.onProfil(Profil(nom: widget.profil.nom, etreHero: v)),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: cs.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Lecture", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ThemeLecture.values.map((t) {
                    final actif = r.theme == t;
                    return ChoiceChip(
                      label: Text(t.name, style: TextStyle(color: actif ? Colors.white : _couleurs[t]!.txt)),
                      selected: actif,
                      backgroundColor: _couleurs[t]!.bg,
                      selectedColor: cs.primary,
                      onSelected: (_) => widget.onReglages(_r(theme: t)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  Text("Taille du texte", style: TextStyle(color: cs.outline, fontSize: 12)),
                  Expanded(
                    child: Slider(
                      min: 15, max: 24, divisions: 9,
                      value: r.fontSize,
                      label: "${r.fontSize.round()} px",
                      onChanged: (v) => widget.onReglages(_r(fontSize: v)),
                    ),
                  ),
                  Text("${r.fontSize.round()} px", style: TextStyle(color: cs.outline, fontSize: 12)),
                ]),
                Row(children: [
                  Text("Lumière", style: TextStyle(color: cs.outline, fontSize: 12)),
                  Expanded(
                    child: Slider(
                      min: 0.6, max: 1.0, divisions: 8,
                      value: r.luminosite,
                      label: "${(r.luminosite * 100).round()} %",
                      onChanged: (v) => widget.onReglages(_r(luminosite: v)),
                    ),
                  ),
                  Text("${(r.luminosite * 100).round()} %", style: TextStyle(color: cs.outline, fontSize: 12)),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: cs.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Création", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Row(children: [
                  Text("Pages max par livre", style: TextStyle(color: cs.outline, fontSize: 12)),
                  Expanded(
                    child: Slider(
                      min: 10, max: 60, divisions: 50,
                      value: r.maxPages.toDouble(),
                      label: "${r.maxPages}",
                      onChanged: (v) => widget.onReglages(_r(maxPages: v.round())),
                    ),
                  ),
                  Text("${r.maxPages}", style: const TextStyle(fontWeight: FontWeight.bold)),
                ]),
                Text("Recommandation : 30 pages max pour le confort de lecture.",
                    style: TextStyle(color: cs.outline, fontSize: 11)),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: cs.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Génération IA (API Mistral)", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(
                  "Clé stockée uniquement sur l'appareil (BYOK). Sans clé, la génération est simulée localement.",
                  style: TextStyle(color: cs.outline, fontSize: 12),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _apiKey,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: "Clé API Mistral"),
                  onChanged: (v) => widget.onReglages(_r(apiKey: v, useApi: v.isEmpty ? false : r.useApi)),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Appeler l'API réelle à la création"),
                  subtitle: Text(
                    "Sans clé, la génération est simulée localement.",
                    style: TextStyle(color: cs.outline, fontSize: 12),
                  ),
                  value: r.useApi && r.apiKey.isNotEmpty,
                  onChanged: r.apiKey.isEmpty ? null : (v) => widget.onReglages(_r(useApi: v)),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  value: r.apiModel,
                  decoration: const InputDecoration(labelText: "Modèle de texte"),
                  items: _modelesAvecValeur(modelesTexteMistral, r.apiModel)
                      .map((m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(m.libelle, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => widget.onReglages(_r(apiModel: v!)),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: r.apiModelImage,
                  decoration: const InputDecoration(labelText: "Modèle des illustrations (bande dessinée)"),
                  items: _modelesAvecValeur(modelesImageMistral, r.apiModelImage)
                      .map((m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(m.libelle, overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (v) => widget.onReglages(_r(apiModelImage: v!)),
                ),
                const SizedBox(height: 6),
                Text(
                  "Modèles hébergés par Mistral (La Plateforme), facturés sur votre clé BYOK.",
                  style: TextStyle(color: cs.outline, fontSize: 11),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: cs.surface,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Bibliothèque", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: cs.error),
                    onPressed: () => widget.onLivres([]),
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: Text("Vider la bibliothèque (${widget.livres.length})"),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
