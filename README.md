# Saaquib Labs Homebrew tap

```bash
brew install saaquiblabs/tap/<formula>
```

| Formula | What |
|---|---|
| [`lost-buttons`](https://github.com/saaquiblabs/lost-buttons) | Your mouse's side buttons, back on macOS. |
| [`curtain`](https://curtain.saaquiblabs.com) (cask) | Brightness for every screen, and turn any screen off, from the menu bar. Builds on your Mac and goes in /Applications. |

## Releasing

After tagging `vX.Y.Z` and creating its GitHub release (`gh release create vX.Y.Z`):

```bash
Tools/release-source.sh curtain X.Y.Z        # or: lost-buttons X.Y.Z
```

It uploads the tag's source tarball to the release and points the cask/formula at it (url, sha256,
and the cask's version). Homebrew then downloads from the release, so GitHub counts each install and
upgrade as a download. The apps themselves never make a network request.
