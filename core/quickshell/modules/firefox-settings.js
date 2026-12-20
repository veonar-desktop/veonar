.pragma library

// The settings that the Firefox profile manager (FirefoxProfilesView.qml) shows as switches.
//   pref     name in about:config
//   normal   the value when the file doesn't have it: Firefox's default, or the one from
//            Veonar's policy (conf/firefox/policies/policies.json)
//   choices  [value, label] pairs; without them it's an on/off switch
//   invert   the switch shows the opposite of the value
// Everything else in a profile's file is listed under "Other settings".
var groups = [
    { name: "Layout", settings: [
        { pref: "sidebar.verticalTabs", normal: false, title: "Vertical tabs",
          text: "Tabs in the sidebar instead of on top" },
        { pref: "sidebar.position_start", normal: true, title: "Sidebar side",
          choices: [[true, "Left"], [false, "Right"]] },
        { pref: "browser.toolbars.bookmarks.visibility", normal: "newtab", title: "Bookmarks bar",
          choices: [["always", "Always"], ["newtab", "New tab only"], ["never", "Never"]] },
        { pref: "browser.tabs.inTitlebar", normal: 2, title: "Title bar",
          text: "A separate bar with the window title",
          choices: [[2, "Automatic"], [0, "Show"], [1, "Hide"]] },
        { pref: "browser.tabs.hoverPreview.showThumbnails", normal: true, title: "Pictures in tab previews",
          text: "When the mouse rests on a tab" },
        { pref: "privacy.userContext.newTabContainerOnLeftClick.enabled", normal: false, title: "Ask for a container",
          text: "The new tab button lists your containers" }
    ] },
    { name: "Start and downloads", settings: [
        { pref: "browser.startup.page", normal: 1, title: "Firefox starts with",
          choices: [[3, "Last session"], [1, "Home page"], [0, "Blank page"]] },
        { pref: "browser.startup.homepage", normal: "chrome://browser/content/blanktab.html", title: "Home page",
          choices: [["chrome://browser/content/blanktab.html", "Blank"], ["about:home", "Firefox Home"]] },
        { pref: "browser.newtabpage.enabled", normal: false, title: "Firefox Home in new tabs",
          text: "Off: new tabs are blank" },
        { pref: "browser.download.useDownloadDir", normal: false, invert: true, title: "Ask where to save downloads" }
    ] },
    { name: "Privacy", settings: [
        { pref: "dom.security.https_only_mode", normal: true, title: "HTTPS-Only mode",
          text: "Asks before opening a site without encryption" },
        { pref: "privacy.globalprivacycontrol.enabled", normal: true, title: "Global Privacy Control",
          text: "Tells sites not to sell or share your data" },
        { pref: "browser.search.suggest.enabled.private", normal: false, title: "Search suggestions in private windows",
          text: "On: what you type goes to the search engine" }
    ] },
    { name: "Passwords and forms", settings: [
        { pref: "signon.rememberSignons", normal: true, title: "Offer to save passwords",
          text: "Turn it off if you use a password manager" },
        { pref: "signon.management.page.breach-alerts.enabled", normal: true, title: "Warn about leaked passwords" },
        { pref: "extensions.formautofill.addresses.enabled", normal: false, title: "Save and fill addresses" },
        { pref: "extensions.formautofill.creditCards.enabled", normal: false, title: "Save and fill cards" }
    ] },
    { name: "Media", settings: [
        { pref: "media.eme.enabled", normal: false, title: "Play protected video (DRM)",
          text: "Netflix, Spotify and others need it; it downloads closed-source code from Google" },
        { pref: "media.videocontrols.picture-in-picture.video-toggle.enabled", normal: true,
          title: "Picture-in-picture button", text: "On videos, when the mouse is over them" }
    ] }
]

var known = {}
groups.forEach(g => g.settings.forEach(s => known[s.pref] = s))

// Bookkeeping that Veonar's defaults need, nothing to decide.
var quiet = ["sidebar.newTool.migration.passwords"]

var addonNames = { "uBlock0@raymondhill.net": "uBlock Origin", "addon@darkreader.org": "Dark Reader" }
