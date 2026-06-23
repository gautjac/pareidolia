# Pareidolia

*Un pokédex des choses-qui-ressemblent-à-des-choses.*

La **paréidolie**, c'est le don humain de voir des visages et des bêtes dans les nuages,
l'écorce, les taches d'eau, le marbre, le gravier, les carreaux. Pareidolia en fait un
**bestiaire à collectionner** : tu vises une texture avec la caméra (ou tu choisis une
photo), l'**œil de Claude** y débusque les créatures cachées — chacune avec un nom
fantaisiste, un caractère d'une ligne, et une région approximative où elle se cache. L'app
entoure les créatures d'un trait dessiné à la main, et tu gardes celles que tu aimes dans
**Le Bestiaire**, ta collection illustrée qui grandit.

Native SwiftUI, iOS 17+. Local-first (SwiftData). FR-first québécois.

---

## Ce que ça fait

- **Cacher** — caméra en direct *et* choix d'une photo existante. Vise une texture, prends
  la photo ; l'image part vers Claude vision (`claude-opus-4-8`, ta propre clé).
- **L'œil** — Claude renvoie en **JSON strict** (via `tool_use` forcé) un tableau de
  créatures : `{ name, personality, box:{x,y,w,h} }` en coordonnées normalisées 0–1. S'il
  n'y a rien : *« Rien ne se cache ici… essaie une autre texture. »*
- **Marqueurs** — chaque créature est entourée d'un cercle doux, dessiné à la main (trait
  irrégulier, léger halo doré, respecte « Réduire les animations »). Touche-le pour
  rencontrer la créature.
- **Le Bestiaire** — grille illustrée des créatures collectionnées ; fiche détaillée avec
  la créature *dans son décor*, son nom, son caractère, la date, un lieu et une note
  éditables.
- **Onboarding** léger et sautable qui explique la paréidolie.

## Identité visuelle

Crépusculaire et storybook : fonds violet-encre, parchemin chaud, accent or « lunaire »
pour le moment de la reconnaissance. Titres en serif (le merveilleux), corps en
rounded sans (le calme). Cercles dessinés à la main plutôt que des rectangles cliniques.

---

## Construire

Stack native de l'Atelier : **XcodeGen** (`project.yml` → `Pareidolia.xcodeproj`).

```bash
brew install xcodegen      # si besoin
./gen.sh                   # = xcodegen generate
xcodebuild -scheme Pareidolia \
  -destination 'platform=iOS Simulator,name=iPhone 17' build
```

- Bundle id : `app.atelier.pareidolia` · module `Pareidolia`
- Signature : `DEVELOPMENT_TEAM=9WZ66DZ69J`, automatique · cible iOS 17.0+ · Swift 5 mode
- L'icône se régénère avec `swift scripts/make-icon.swift`.

Le `.xcodeproj` n'est **pas** committé (généré par XcodeGen, comme dans `topo`).

---

## Clé API — à toi de la coller

Pareidolia appelle l'API Anthropic **directement** (URLSession, pas de SDK officiel Swift)
avec **ta propre clé**. Au premier lancement, l'onboarding propose de la coller ; tu peux
aussi le faire (ou l'effacer) dans **Réglages**. Elle est stockée dans le **trousseau**
(Keychain), jamais dans `UserDefaults` ni en clair. Rien ne quitte l'appareil sauf l'image
que tu demandes explicitement à Claude de regarder, envoyée à `api.anthropic.com` avec
l'en-tête `x-api-key`.

Modèle : `claude-opus-4-8`, vision + `tool_choice` forcé sur `report_creatures` pour
garantir un JSON validé. Les boîtes sont **approximatives par nature** — c'est une
intuition sur une tache, pas de la détection d'objets.
