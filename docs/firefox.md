# Firefox

"Firefox" in the launcher opens the default profile. Veonar makes it at the first start: vertical tabs on the right, a small toolbar, no bookmarks bar, the last session restored, Veonar's colors, and containers for Personal and Work. You can change all of that in Firefox.

If one Firefox is enough for you, there is nothing more to do. For more, open the profile manager: "Manage Profiles" at Firefox in the launcher (press → on Firefox), or `veonar-firefox manage`. It lists your profiles and can create, edit, clone, export, import and remove them, and choose the default. A clone is the profile as it is in Firefox now, also with changes you didn't save to its file: settings, add-ons, toolbar, containers and pinned tabs, but no logins or history. Pinned tabs are only copied between profiles: they are never in the settings file or an export. As a command: `veonar-firefox clone daily work`.

Everything it does is also a command, `veonar-firefox`, which makes profiles from small files. Every profile is separate: its own logins, history, cookies, add-ons and settings, its own launcher entry, and it can run next to the others. Firefox profiles from before Veonar are not touched: `firefox` in a terminal still opens them.

## Make a profile

```bash
veonar-firefox create daily --name "Firefox Daily"
```

Start it from the launcher and change whatever you like, in Firefox's settings or in `about:config`. Then see what you changed, and choose what goes into the file:

```bash
veonar-firefox changes daily
veonar-firefox save daily
```

After editing the file by hand, close that Firefox and bring it in:

```bash
veonar-firefox apply daily
```

`create` can also start from a file: `--from FILE`, or `--from default` for Veonar's defaults.

## Look

Each profile has Veonar's Gruvbox colors or Firefox's own dark ones: "Colors" in the profile manager, or `"look"` in the file. It takes effect after Apply, at the next start.

The colors are for Firefox's window and its own pages, such as the settings. Websites keep theirs. A theme from addons.mozilla.org doesn't mix well with Veonar's look: choose Firefox's for that profile.

Veonar only sets colors and leaves the layout alone. They are in `/usr/share/veonar/firefox/`, so an update reaches every profile. If a profile has its own `chrome/userChrome.css`, it is never overwritten.

## Choose the default

```bash
veonar-firefox default daily
```

"Firefox" in the launcher now opens `daily`, with the logins and history it had, and its separate launcher entry goes away. **The old default is deleted for good**, with its logins, history and bookmarks, so you have to type its name first. Close it before that.

`veonar-firefox default` shows which profile it is. If you remove the default profile, "Firefox" starts with a fresh one.

## Export and import

```bash
veonar-firefox export daily daily.json
veonar-firefox import daily.json --as work
```

An export is the profile's file: settings, add-on names, toolbar and container names, without logins, history or cookies. It points out values to look at before you share it, such as addresses. Changes inside Firefox that you didn't save are not in it.

An import always makes a new profile and shows everything in the file first. Settings can weaken Firefox, so only import files from people you trust; the profile manager marks the ones Veonar doesn't know.

## For every profile

Firefox reads `/etc/firefox/policies/policies.json` in every profile, also in those not made by `veonar-firefox` (`about:policies` shows it):

| What | Can be changed in Firefox |
|---|---|
| Data collection and studies off | no |
| Tracking protection on Strict | no, but it can be turned off for a single site |
| HTTPS-Only mode, AI features off, Global Privacy Control on | yes |
| DuckDuckGo as the search engine, Bing and Perplexity removed | yes |
| uBlock Origin, added once | yes, and it can be removed |
| Blank start page and new tabs, no sponsored content, downloads ask where to save, no saved addresses and cards | yes |

The search engine is set here and not per profile, because Firefox protects that choice against programs that change it.

## The file

`~/.config/veonar/firefox/daily.json`:

```json
{
  "version": 1,
  "name": "Firefox Daily",
  "icon": "firefox",
  "look": "veonar",
  "settings": {
    "browser.startup.page": 3
  },
  "enforced": {
    "browser.urlbar.suggest.searches": false
  },
  "addons": [
    "uBlock0@raymondhill.net"
  ],
  "containers": [
    { "name": "Work", "icon": "briefcase", "color": "red" }
  ]
}
```

| Entry | Meaning |
|---|---|
| `version` | Version of this format, always `1` |
| `name`, `icon` | For the launcher. The icon is a name from the icon theme or a full path |
| `look` | Optional: `veonar` or `firefox`. Without it: `firefox` |
| `settings` | Starting values. Firefox may change them later, and your change stays until you edit the value here |
| `enforced` | Set again at every start. A change inside Firefox lasts until it is closed |
| `addons` | IDs from addons.mozilla.org (`about:support` lists them). Installed once: an add-on you remove in Firefox stays removed |
| `toolbar` | Optional: where the buttons are. Arrange them in Firefox, then `veonar-firefox save daily toolbar` |
| `containers` | Optional, and only used for a new profile: replacing containers later would delete the logins in them |

Setting names are the ones in `about:config`; values are `true`, `false`, whole numbers or texts. A setting or add-on that you take out of the file goes back to Firefox's default or is removed, but a value you changed inside Firefox is kept.

## Good to know

- **First start:** every profile skips Firefox's welcome setup, and shows its data notice as a bar instead of an extra tab. Only this very first start opens Firefox's own home page
- **Private data:** account names, IDs and the last used folders are never shown by `changes` and can't be saved. Look at your own values before sharing a file, for example a home page
- **What `changes` doesn't see:** the search engine, permissions of single sites, and the settings inside add-ons
- **Bookkeeping:** Firefox stores many values for itself. They are hidden, and so are settings that an add-on controls (uBlock Origin turns off prefetching); `changes --all` shows them, and also what the system policy brought in
- **"Now Firefox's default, or the same as it":** Firefox doesn't store a value that equals its default, so the two can't be told apart
- **Add-ons** are downloaded from addons.mozilla.org. Firefox checks Mozilla's signature and updates them itself

## Remove a profile

```bash
veonar-firefox remove daily
```

This deletes its logins, history, bookmarks, cookies and add-ons for good, so it asks you to type the name first. The file in `~/.config/veonar/firefox/` stays, and `veonar-firefox create daily` makes a fresh profile from it. To delete the file too, also later, add `--file`; if it is a link, only the link goes.
