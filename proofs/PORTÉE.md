# Preuve et portée du candidat

La spécification traite une transaction, un ensemble Part fini non vide et un prédicat d'octroi hétérogène Chk. Sound contraint le niveau auquel un droit exclusivement ancien ou nouveau peut être accordé. Un ancien octroi incrémente infl[p]. Seule l'action Land décrémente ce nombre lors de la visibilité à la cible. EndDrain impose tous les compteurs nuls. Cette sémantique constitue l'hypothèse physique H-DRAIN. La preuve n'établit pas à elle seule qu'un participant RTL fournit un compteur fidèle.

Le texte du lot 1 a été soumis à TLAPS. La construction de preuve n'aboutissait pas dans le budget de la première tentative. La preuve révisée réduit l'induction aux huit cas des actions et au pas silencieux (sept actions explicites, plus stutter). Une première version révisée avait deux obligations ouvertes sur 40. Le typage de l'état initial dispose maintenant de son lemme Isabelle et la portée du quantificateur de EndDrain est explicite. L'appartenance de la phase suivante à p2 apparaît en dehors du quantificateur. Sous l'hypothèse Part non vide, cette clarification conserve la sémantique. La conclusion utilise PTL. Le journal tlaps-clean.log provient d'un répertoire de travail neuf. L'unité de vérification est le module chargé depuis les sources de ce candidat.

| Obligation Z3 | Formule interrogée | Correspondance |
|---|---|---|
| init | ¬I(L=0,F=0,h=0,flags=false) | InitInv |
| GrantOld | I ∧ L[p]=0 ∧ ¬I(après incrément de F[p] et mise à jour du témoin historique) | Step0 |
| GrantNew | I ∧ L[p]=2 ∧ ¬I(après témoin de nouveau droit) | Step1 |
| Land | I ∧ F[p]>0 ∧ ¬I(après décrément) | Step2 |
| ToLevel1 | I ∧ h=0 ∧ L[p]=0 ∧ ¬I(L[p]←1) | Step3 |
| EndPhase1 | I ∧ h=0 ∧ (∀p L[p]≥1) ∧ ¬I(h←1) | Step5 |
| EndDrain | I ∧ h=1 ∧ (∀p F[p]=0) ∧ ¬I(h←2) | Step6 |
| ToLevel2 | I ∧ h=2 ∧ ¬I(L[p]←2) | Step4 |
| Stutter | I ∧ ¬I | Step7 |
| safety | I ∧ ¬(ordre ∧ vidange ∧ témoins d'octroi cohérents) | Safety, composante d'état |

Le script encode les participants en sorte non interprétée non vide, les niveaux et compteurs en tableaux d'entiers. h encode trois phases et les gardes représentent les autorisations maximales permises par Sound. La recherche d'un état antérieur et d'un acteur est existentielle, les contraintes globales de l'invariant quantifient tous les participants. Les dix réponses sont UNSAT. Les huit contrôles SAT vérifient que chaque garde est compatible avec l'invariant. Ils ne suffisent pas à établir l'accessibilité de tous ces états. Stutter est une tautologie de conservation. Les deux expériences négatives de Z3 sont des témoins abstraits, dont le second est une simple valuation de deux booléens.

Le fichier serial_composition.py énumère séparément les étapes traduction, classification, permission, contrôle de région et visibilité pour une IOVA et deux politiques. Les paires (source originale, adresse cible finale) déterminent l'oracle. La cohérence exige une barrière contre les requêtes partiellement traitées et l'invalidation des entrées concernées avant publication. Ce modèle ne donne ni séquence normative des commandes CPU et IOMMU ni preuve de la version concurrente.

Le wrapper matériel à deux voies est testé en simulation. Le recyclage d'époque après épuisement exige un reset à froid et une purge globale des participants. Une panne ou une réponse éternellement absente peut bloquer la progression. La preuve du modèle à une transaction ne certifie pas ce wrapper.
