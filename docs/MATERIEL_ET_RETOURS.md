# Fonctionnalités : matériel, dons, prêts et retours

## Formulaires Android (tablette)

- **Don** : Toner (modèles `E-STUDIO2518A`, `E-STUDIO2515A`, `E-STUDIO6516AC`), Souris, Clavier, Ordinateur, Casque audio TT, Autre (champ de saisie libre).
- **Prêt** : Clé, VPJ, Chargeur ordinateur, Chargeur USB-C, Ordinateur, Airbox, Flybox, Enrouleur, Téléphone (matériel), Autre.
- Champs communs : quantité, bénéficiaire/service, commentaire/observations facultatif, signature de remise facultative et identité du signataire si signée.
- Les bacs de récupération passent pour le moment par `Autre` avec précision de la référence dans les observations.

## Cahier et retours

Sur la tablette et l'interface Web, le cahier affiche les opérations enregistrées. Les cartes d'historique permettent d'effectuer toutes les actions :
- **Marquer comme rendu** (prêts en cours) : validation + commentaire de retour facultatif (max. 1 000 caractères) ;
- **Changer de type (Don ↔ Prêt)** : conversion directe avec boite de dialogue de confirmation (réinitialise le statut de prêt et de retour le cas échéant) ;
- **Supprimer** : suppression définitive de la transmission avec confirmation de sécurité ;
- **Télécharger le bon (PDF)** : téléchargement du reçu d'accusé de réception.

## Backend et catalogue

Le catalogue provient de `equipment_catalog` (PostgreSQL), initialisé de façon idempotente par `backend/sql/001_schema.sql`. Routes :

- `GET /equipment-catalog?type=don|pret`
- `GET /transmissions` ; `GET /transmissions?days=7` ; `GET /transmissions?q=...`
- `POST /transmissions`
- `PATCH /transmissions/:id/return` avec JSON `{ "returnComment": "..." }`
- `PATCH /transmissions/:id/type` avec JSON `{ "type": "don"|"pret" }`
- `DELETE /transmissions/:id`
- `GET /transmissions/:id/signature` (authentifiée)

Voir [ARCHITECTURE.md](ARCHITECTURE.md) et [SIGNATURES_RGPD.md](SIGNATURES_RGPD.md).
