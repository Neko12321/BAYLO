# BAYLO — PlayAural base

Upstream: https://github.com/Daoductrung/PlayAural
Pinned revision: afde6699cfc0338ba89fb05cf00c2e7301bada29

This branch preserves the previous Flutter prototype and adds the complete upstream platform as a pinned Git submodule, not a rewritten demo. Fetch it with:

```sh
git clone --branch playaural-base --recurse-submodules https://github.com/Neko12321/BAYLO.git
```

The upstream directory `playaural/` includes the Expo/React Native mobile client, Python WebSocket server, web and desktop clients, game catalog, and LiveKit voice integration. Follow its README and deployment documentation for a separate test environment. Do not point BAYLO users at the upstream public server.

Upstream code is GPL-3.0-or-later. Keep its LICENSE and THIRD_PARTY_NOTICES. Upstream explicitly states that its sound, music, artwork and other third-party assets do not automatically inherit the GPL; do not mirror or redistribute unverified assets. Review dependencies, game brands, data, and individual asset rights before release. The original repository remains linked rather than duplicated for that reason.

Migration goals: retain full multiplayer games and existing accessible UI, apply BAYLO branding and a white theme, translate to Turkish, use own server and voice credentials, enforce age-appropriate moderation, and disable poker/blackjack and other gambling-style titles before testing with minors. No deposits, cash-outs, or paid game entry. No public deployment, APK build, or server configuration has been performed by adding this dependency.

The original master branch is unchanged.
