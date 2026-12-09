## GazeTranslate

### Le problème
Les traducteurs embarqués (Meta AI, RayNeo…) fonctionnent en mode on-demand : l'utilisateur doit explicitement demander « traduis ce texte ». Dans la vraie vie, on ne demande pas — on regarde. Un panneau, un menu, une inscription : le regard s'y pose, le cerveau attend la traduction. Ce décalage entre intention et action est une friction inutile.

### L'idée
Un service léger qui tourne en arrière-plan sur les lunettes Meta Ray-Ban Display et qui :

- Détecte (toujours) — un pipeline OCR ultra-léger scanne les frames de la caméra à faible fréquence (~2 fps) pour repérer les zones de texte. Coût GPU/CPU négligeable.
- Attire (quand le regard s'attarde) — dès que le regard du porteur reste > 1,5 s sur une zone texte détectée, le système s'active.
- Traduit (à la demande implicite) — un modèle NMT (local ou cloud) traduit la zone et affiche le résultat en overlay sur le display, ou le lit à voix haute.

**Contexte**
Tu développes une app compagnon iOS/Android qui se connecte aux Meta Ray-Ban Display via le **Meta Wearables Device Access Toolkit**. L'objectif : traduire automatiquement un texte visible dès que l'utilisateur s'y attarde du regard, sans commande vocale ni bouton.

**Architecture**

```
[Camera @ 2 fps] → [Text Detection (PaddleOCR-lite)] → [Gaze/IMU gate] → [NMT (M2M100 local)] → [Display overlay / TTS]
```

**Pipeline détaillé**

1. **Acquisition**
   - Stream caméra via `DeviceCamera` (SDK Meta Wearables), 2 fps, résolution réduite (640×480 max).
   - Buffer circulaire de 5 frames pour le gating temporel.

2. **Détection de texte (toujours actif, léger)**
   - `PaddleOCR-lite` en mode `det` uniquement (pas de rec).
   - Filtre : zone texte > 200 px², confiance > 0.7.
   - Sortie : list de bounding boxes + score, mises à jour toutes les 500 ms.
   - Si 0 zone détectée → sleep, ne pas déclencher la suite.

3. **Gating par fixation (trigger)**
   - Utiliser l'IMU (gyro + accéléromètre) du SDK pour estimer la direction du regard relative à l'axe caméra.
   - Règle : une bbox texte est "ciblée" si le vecteur regard intersecte la bbox pendant **≥ 1 500 ms** consécutifs.
   - Débounce : une fois traduite, la même zone ne re-trigger pas avant 10 s.

4. **Traduction (uniquement sur trigger)**
   - Rec de la bbox → `M2M100` (Meta, multilingue, < 50 ms sur iPhone 15 Pro).
   - Fallback cloud : API Google Translate si latence locale > 200 ms.
   - Détection de langue source via `fasttext lid.176`.

5. **Affichage**
   - Si display disponible : overlay semi-transparent (fond noir 60 % opacité, texte blanc, police sans-serif 24 pt) positionné dans la bbox source.
   - Si audio-only : TTS local (Siri/Google TTS) en langue cible.
   - Timeout affichage : 8 s, puis fade-out.

**Contraintes**

| Paramètre | Cible |
|---|---|
| Latence trigger → affichage | < 500 ms |
| Consommation batterie (idle) | < 5 %/h |
| Consommation batterie (active) | < 15 %/h |
| Mémoire RAM | < 300 MB |
| Réseau | Optionnel (fallback local) |

**Livrables MVP**

1. App compagnon iOS qui se connecte au `MockDeviceKit` (pas besoin de lunettes physiques).
2. Pipeline complet détect → gate → traduit → overlay simulé.
3. Screen recording de la démo (2-3 s) montrant : regard posé sur un menu → texte traduit apparaît.

**Out of scope (v1)**
- Eye-tracking dédié (attendre le hardware).
- Traduction de conversation orale.
- Multi-zones simultanées.
- Mode hors-ligne complet (les packs de langues M2M100 suffisent pour l'MVP).

**Stack**
- Swift (iOS) + Meta Wearables SDK
- PaddleOCR-lite (CoreML-converted)
- M2M100 (CoreML ou ONNX Runtime)
- fasttext (C++ via bridging header)

