# Keys

`veonar.asc` is the public key of Veonar's packages and ISO. pacman only installs the packages if they are signed with it.

```
Veonar Packages <packages@veonar.io>
4F98 A6FA 8529 4614 7257  CFEE D2FA 34F0 0591 F225
```

To compare it with the file:

```bash
gpg --show-keys keys/veonar.asc
```

The package `veonar-keyring` brings this key, and later changes to it, to your system.

The main key is kept offline and never signs packages or ISOs itself. A subkey does that: it expires after two years, and can be replaced without anyone having to trust a new key.
