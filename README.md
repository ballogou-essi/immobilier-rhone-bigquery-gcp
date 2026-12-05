# Analyse du marché immobilier du Rhône (DVF)
![Google Cloud](https://img.shields.io/badge/Google_Cloud-4285F4?logo=googlecloud&logoColor=white)
![BigQuery](https://img.shields.io/badge/BigQuery-669DF6?logo=googlebigquery&logoColor=white)
![SQL](https://img.shields.io/badge/SQL-336791?logo=postgresql&logoColor=white)
![Data Studio](https://img.shields.io/badge/Data_Studio-4285F4?logo=looker&logoColor=white)
![Données](https://img.shields.io/badge/Données-DVF_data.gouv.fr-0055A4)


Un rapport interactif qui répond à une question simple : **combien coûte le mètre carré dans le Rhône, et comment cela varie-t-il selon la commune, le type de bien et le temps ?**

## Dashboard Data Studio (Looker Studio)
👉 [Voir le rapport en grand](rapport.png)

![Démonstration du rapport](Demo.gif)

## Résultat en bref

| Indicateur | Valeur |
|---|---|
| Ventes analysées (maisons et appartements) | 29 802 |
| Prix médian au m² | 3 885,06 € |
| Période | mars 2025 à juin 2026 |
| Territoire | Département du Rhône (69) |

Le rapport contient deux chiffres clés, une courbe d'évolution par trimestre, la répartition maisons et appartements, le prix selon le nombre de pièces, un tableau par commune et une carte où chaque commune est une bulle (taille : nombre de ventes, couleur : prix au m², du jaune au rouge).

## Pourquoi ce projet

Je voulais prendre en main les outils de données de Google Cloud sur un cas concret, avec des données réelles, imparfaites, et un objectif clair : produire quelque chose de compréhensible par un non-spécialiste.

Ce que le projet m'a demandé de faire :

| Compétence | Mise en pratique dans le projet |
|---|---|
| **SQL** (BigQuery) | Nettoyer des données brutes, créer des tables dérivées, calculer des médianes et des comptages de ventes distinctes. |
| **Qualité des données** | Identifier les lignes inutilisables (prix symboliques, surfaces nulles, ventes qui ne sont pas des ventes) et justifier chaque filtre. |
| **Rigueur des indicateurs** | Compter des ventes distinctes plutôt que des lignes, utiliser la médiane plutôt que la moyenne. |
| **Visualisation** (Data Studio) | Choisir le bon graphique pour chaque question, soigner les couleurs, les titres et la lisibilité. |
| **Communication** | Rédiger des libellés simples et un rapport compréhensible sans connaître l'immobilier ni les données. |
| **Cloud** | Utiliser Google Cloud (projet, BigQuery, mode gratuit Sandbox) et composer avec ses limites. |

## Comment le projet est construit

<img width="1332" height="298" alt="image" src="https://github.com/user-attachments/assets/db44aefe-4744-4fd9-b4ef-477de7163250" />

1. **Import** : le fichier DVF du Rhône (données publiques de l'État) est chargé dans BigQuery.
2. **Nettoyage** (`ventes_propres`) : on ne garde que les vraies ventes de maisons et d'appartements, avec un prix et une surface exploitables, et on calcule le prix au m².
3. **Préparation de la carte** (`communes_carte`) : une ligne par commune, avec le nombre de ventes, le prix médian et la position.
4. **Rapport** : Data Studio lit ces deux tables et affiche les graphiques, le tableau et la carte.

Toutes les requêtes sont dans [`requetes_dvf.sql`](requetes_dvf.sql), commentées pas à pas.

## Les décisions qui comptent

| Décision | Raison |
|---|---|
| Filtrer sur `Vente`, `Maison` et `Appartement` | Un prix au m² n'a de sens que pour des ventes de logements. Donations, terrains et locaux commerciaux faussent le résultat. |
| Écarter prix inférieurs à 10 000 € et surfaces de 9 m² ou moins | Ces lignes correspondent à des prix symboliques ou à des surfaces quasi nulles qui font exploser un prix au m². |
| Compter les ventes distinctes | Une vente peut comporter plusieurs biens (logement, cave, parking). Compter les lignes gonflerait le nombre de ventes (113 321 lignes pour 29 802 ventes). |
| Médiane plutôt que moyenne | Quelques prix atypiques tirent la moyenne. La médiane reste représentative. |
| Aucun filtre de valeurs extrêmes dans les chiffres clés | Choix volontaire : ne pas supprimer de données sans décision explicite. |
| Filtre de 500 à 15 000 € par m² sur la carte uniquement | Quelques communes aux prix aberrants écrasaient l'échelle de couleurs de la carte. Ce filtre ne s'applique qu'à ce graphique. |

## Limites

Je les indique volontairement : elles font partie du travail.

- **Échantillon** : le rapport couvre les ventes présentes dans le fichier utilisé, pas tout le marché.
- **Prix au m² des ventes à plusieurs biens** : dans DVF, le prix total est répété sur chaque ligne d'une même vente. Pour ces ventes, le prix au m² calculé ligne par ligne peut être faussé. Une amélioration consisterait à calculer le prix au m² par vente (prix total divisé par la somme des surfaces).
- **Position des bulles** : moyenne des coordonnées des ventes de la commune, et non le centre officiel de la commune.
- **Infobulle de la carte** : dans une fenêtre étroite, elle peut être coupée par le bord de la carte.
- **Données figées** : le rapport ne se met pas à jour avec de nouvelles ventes.
- **Tables temporaires** : en mode gratuit, BigQuery Sandbox supprime les tables après 60 jours (environ le 30 janvier 2027 pour ce projet). 

## Reproduire le projet

1. Télécharger le fichier DVF du Rhône sur [data.gouv.fr](https://www.data.gouv.fr).
2. Créer un projet Google Cloud gratuit, ouvrir BigQuery et créer un jeu de données `dvf`.
3. Importer le fichier dans une table `Ventes69`.
4. Exécuter `requetes_dvf.sql` dans l'éditeur de requêtes BigQuery.
5. Dans Data Studio, créer un rapport et le connecter aux tables `ventes_propres` et `communes_carte`.

## Pistes d'amélioration

- Calculer le prix au m² par vente plutôt que par ligne.
- Étendre l'analyse à d'autres départements et à plusieurs années.
- Comparer les arrondissements de Lyon au reste du département.
- Héberger les données dans un projet avec facturation pour qu'elles n'expirent pas.

## Stack

Google Cloud Platform, BigQuery (SQL), Data Studio (anciennement Looker Studio), données DVF (data.gouv.fr).

## Liens
- Données sources : [DVF sur data.gouv.fr](https://www.data.gouv.fr)
