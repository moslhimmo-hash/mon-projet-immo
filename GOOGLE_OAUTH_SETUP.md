# Configurer la connexion Google (Google OAuth) sur Cozimo

Le bouton **"Continuer avec Google"** est déjà présent dans l'app (modale de connexion/inscription). Tant que les identifiants Google n'ont pas été créés et branchés, il affiche un message clair :
> *"La connexion avec Google n'est pas encore configurée pour cette app."*

Ce guide explique comment activer réellement la connexion Google, en deux étapes : créer les identifiants côté **Google Cloud Console**, puis les brancher côté **Supabase**.

---

## Étape 1 — Créer les identifiants OAuth sur Google Cloud Console

1. Aller sur [console.cloud.google.com](https://console.cloud.google.com/).
2. En haut de la page, créer un nouveau projet (ou sélectionner un projet existant dédié à Cozimo).
3. Dans le menu de gauche : **APIs & Services → OAuth consent screen**.
   - Choisir **External** (sauf si vous utilisez un Google Workspace dédié).
   - Renseigner le nom de l'app (`Cozimo`), l'email de support, et les infos de contact développeur.
   - Enregistrer (les scopes par défaut suffisent pour une simple connexion).
4. Toujours dans **APIs & Services**, aller dans **Credentials**.
5. Cliquer sur **Créer des identifiants → OAuth 2.0 Client ID**.
   - **Type d'application** : `Web application`.
   - **Nom** : `Cozimo Web` (libre).
   - **Authorized JavaScript origins** : ajouter l'URL de production de l'app, par exemple `https://cozimo.fr`.
   - **Authorized redirect URIs** : ajouter l'URL de callback Supabase :
     ```
     https://[PROJECT_ID].supabase.co/auth/v1/callback
     ```
     Pour ce projet, l'URL exacte est :
     ```
     https://Hckpcahdkzfdmvfsfgqt.supabase.co/auth/v1/callback
     ```
6. Cliquer sur **Créer**. Google affiche alors deux valeurs à copier précieusement :
   - **Client ID** (se termine par `.apps.googleusercontent.com`)
   - **Client Secret**

---

## Étape 2 — Brancher les identifiants dans Supabase

1. Aller sur le [dashboard Supabase](https://supabase.com/dashboard) du projet Cozimo.
2. Dans le menu de gauche : **Authentication → Sign In / Providers**.
3. Trouver **Google** dans la liste des providers et l'activer (toggle "Enable").
4. Coller :
   - **Client ID** (copié à l'étape 1)
   - **Client Secret** (copié à l'étape 1)
5. Enregistrer.

À ce stade, Supabase sait rediriger un utilisateur vers Google et récupérer sa session — mais l'app elle-même a aussi besoin du Client ID pour savoir qu'elle peut proposer le bouton.

---

## Étape 3 — Configurer l'app Cozimo

1. Ouvrir `.env.local` à la racine du projet (fichier local, jamais commité sur Git).
2. Renseigner la variable avec le **Client ID** obtenu à l'étape 1 :
   ```
   EXPO_PUBLIC_GOOGLE_CLIENT_ID=votre-client-id.apps.googleusercontent.com
   ```
3. Redémarrer le serveur de dev (`npx expo start`) pour que la variable soit prise en compte.
4. Pour la production (cozimo.fr), ajouter la même variable d'environnement dans la configuration de la plateforme d'hébergement (ex : Vercel, Netlify, etc.) sous le même nom `EXPO_PUBLIC_GOOGLE_CLIENT_ID`.

> Le code (`src/immo-tracker.tsx`) vérifie automatiquement si `EXPO_PUBLIC_GOOGLE_CLIENT_ID` est définie avant d'appeler `supabase.auth.signInWithOAuth({ provider: "google" })`. Si la variable est vide, le bouton reste visible mais affiche un message clair au lieu d'échouer silencieusement — aucun autre changement de code n'est nécessaire une fois les identifiants en place.

---

## Vérification

1. Ouvrir l'app, cliquer sur **"Continuer avec Google"**.
2. Vous devez être redirigé vers l'écran de consentement Google, puis renvoyé vers Cozimo connecté.
3. En cas d'erreur `redirect_uri_mismatch` : vérifier que l'URL de callback dans Google Cloud Console correspond **exactement** à `https://Hckpcahdkzfdmvfsfgqt.supabase.co/auth/v1/callback` (pas de slash final en trop, pas de `http` au lieu de `https`).
4. En cas de message "provider is not enabled" : vérifier que le toggle Google est bien activé dans Supabase (étape 2.3).

---

## Rappel sécurité

- Le **Client Secret** Google ne doit **jamais** être placé dans `.env.local` ni dans le code de l'app (il n'est utilisé que côté serveur, dans Supabase).
- Seul le **Client ID** (public par nature) est nécessaire côté app, via `EXPO_PUBLIC_GOOGLE_CLIENT_ID`.
