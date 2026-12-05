-- =====================================================================
-- Projet : Analyse du marché immobilier du Rhône (69) à partir des DVF
-- Fichier : requetes_dvf.sql
-- Plateforme : Google BigQuery (mode Sandbox, projet GCP gratuit)
-- Dataset : dvf
--
-- Ce fichier regroupe TOUTES les requêtes SQL du projet, dans l'ordre
-- où elles ont été exécutées. Chaque étape est expliquée.
--
-- Schéma général :
--   dvf.Ventes69          (données brutes importées depuis data.gouv.fr)
--        |
--        v   ÉTAPE 1 : nettoyer
--   dvf.ventes_propres    (une ligne = un bien vendu, données filtrées)
--        |
--        v   (utilisée directement par Data Studio pour les graphiques)
--
--   dvf.Ventes69
--        |
--        v   ÉTAPE 2 : agréger par commune
--   dvf.communes_carte    (une ligne = une commune, pour la carte)
--
-- Rappel : en mode Sandbox, les tables expirent au bout de 60 jours
-- (environ le 30 janvier 2027 pour ce projet). Ce fichier permet de tout
-- recréer.
-- =====================================================================


-- ---------------------------------------------------------------------
-- ÉTAPE 0 (hors SQL) : importer les données brutes
-- ---------------------------------------------------------------------
-- La table dvf.Ventes69 n'est pas créée par une requête SQL : elle vient
-- de l'import du fichier DVF du département 69 (Rhône), téléchargé sur
-- data.gouv.fr, via l'interface de BigQuery ("Créer une table" >
-- "Importer"). Elle contient une ligne par "ligne de mutation" : une même
-- vente peut donc apparaître sur plusieurs lignes (un appartement + une
-- cave + un parking, par exemple), toutes avec le même id_mutation.


-- ---------------------------------------------------------------------
-- ÉTAPE 1 : créer la table nettoyée dvf.ventes_propres
-- ---------------------------------------------------------------------
-- Objectif : ne garder que ce qui permet de calculer un prix au m²
-- fiable pour des maisons et des appartements.
--
-- Filtres appliqués :
--   nature_mutation = 'Vente'      -> exclut les donations, échanges,
--                                     ventes en l'état futur d'achèvement...
--   type_local IN (Maison, Appartement)
--                                  -> exclut dépendances, locaux
--                                     commerciaux, terrains.
--   valeur_fonciere > 10000        -> exclut les prix symboliques
--                                     (1 €, ventes entre proches).
--   surface_reelle_bati > 9        -> exclut les surfaces nulles ou
--                                     minuscules (0 m², 1 m²), qui
--                                     feraient exploser le prix au m²
--                                     (division par une surface proche
--                                     de zéro).
--   date_mutation IS NOT NULL      -> la date est indispensable pour
--                                     les graphiques dans le temps.
--
-- Colonnes ajoutées :
--   annee    : année extraite de la date (sert au partitionnement).
--   prix_m2  : valeur_fonciere / surface_reelle_bati, arrondi à 2
--              décimales.
--
-- Partitionnement par année : accélère les requêtes qui filtrent sur
-- l'année et réduit la quantité de données lues (donc le quota gratuit
-- consommé).
--
-- IMPORTANT : aucun filtre sur les valeurs extrêmes de prix au m² n'est
-- appliqué ici. C'est un choix volontaire : on ne supprime pas de données
-- sans décision explicite. Voir la médiane utilisée dans le rapport.

DROP TABLE IF EXISTS `dvf.ventes_propres`;

CREATE TABLE `dvf.ventes_propres`
PARTITION BY RANGE_BUCKET(annee, GENERATE_ARRAY(2014, 2035, 1)) AS
SELECT
  id_mutation,
  CAST(date_mutation AS DATE) AS date_mutation,
  EXTRACT(YEAR FROM CAST(date_mutation AS DATE)) AS annee,
  valeur_fonciere, code_departement, nom_commune, code_postal,
  type_local, surface_reelle_bati, nombre_pieces_principales,
  ROUND(valeur_fonciere / surface_reelle_bati, 2) AS prix_m2
FROM `dvf.Ventes69`
WHERE nature_mutation = 'Vente'
  AND type_local IN ('Maison', 'Appartement')
  AND valeur_fonciere > 10000
  AND surface_reelle_bati > 9
  AND date_mutation IS NOT NULL;


-- ---------------------------------------------------------------------
-- ÉTAPE 2 : créer la table dvf.communes_carte (pour la carte)
-- ---------------------------------------------------------------------
-- Objectif : une ligne par commune / code postal, avec ce qu'il faut
-- pour dessiner une bulle sur une carte.
--
--   nb_ventes       : nombre de ventes DISTINCTES (COUNT DISTINCT sur
--                     id_mutation), pour ne pas compter deux fois une
--                     vente qui a plusieurs lignes.
--   prix_m2_median  : prix médian au m² (la médiane est moins sensible
--                     aux valeurs extrêmes que la moyenne).
--                     APPROX_QUANTILES(..., 100)[OFFSET(50)] = 50e
--                     centile = médiane (calcul approché, rapide).
--   latitude / longitude : moyenne des coordonnées des ventes de la
--                     commune = point où poser la bulle.
--
-- Cette requête part de dvf.Ventes69 (et non de ventes_propres) car il
-- faut les coordonnées GPS, absentes de ventes_propres. Les mêmes
-- filtres qu'à l'étape 1 sont donc répétés.

DROP TABLE IF EXISTS `dvf.communes_carte`;

CREATE TABLE `dvf.communes_carte` AS
SELECT
  code_postal,
  nom_commune,
  COUNT(DISTINCT id_mutation) AS nb_ventes,
  APPROX_QUANTILES(ROUND(valeur_fonciere / surface_reelle_bati, 2), 100)[OFFSET(50)] AS prix_m2_median,
  AVG(latitude)  AS latitude,
  AVG(longitude) AS longitude
FROM `dvf.Ventes69`
WHERE nature_mutation = 'Vente'
  AND type_local IN ('Maison', 'Appartement')
  AND valeur_fonciere > 10000
  AND surface_reelle_bati > 9
  AND latitude IS NOT NULL
GROUP BY code_postal, nom_commune;


-- ---------------------------------------------------------------------
-- ÉTAPE 3 : requêtes de contrôle (facultatif)
-- ---------------------------------------------------------------------
-- Valeurs affichées dans le rapport au moment de sa publication :
--   113 321 lignes dans ventes_propres
--   29 802 ventes distinctes
--   prix médian de 3 885,06 €/m²

-- Nombre de lignes de ventes_propres (attendu : 113 321)
SELECT COUNT(*) AS nb_lignes
FROM `dvf.ventes_propres`;

-- Nombre de ventes distinctes (attendu : 29 802)
SELECT COUNT(DISTINCT id_mutation) AS nb_ventes_distinctes
FROM `dvf.ventes_propres`;

-- Prix médian au m² (attendu : environ 3 885,06)
SELECT DISTINCT PERCENTILE_CONT(prix_m2, 0.5) OVER () AS prix_m2_median
FROM `dvf.ventes_propres`;
