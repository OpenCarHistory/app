# Opening OpenCarHistory from the home screen

The app remains usable in the browser. No app store and no account. The icon opens the home page and gives access to no earlier file. Installing a shortcut does not guarantee offline availability.

## iPhone with Safari

1. Open the site over HTTPS in Safari. Open the share menu, then choose "Add to Home Screen". If necessary, look for this command among the available actions.
2. If the "Open as Web App" option appears, turn it on. Check the name OpenCarHistory and tap "Add".
3. Launch the icon while online. In "Hors ligne" (offline), prepare the copy from this window. Safari and the app added to the home screen may use separate storage.
4. To remove the app, delete the public copy from "Hors ligne", then hold the icon and choose the delete action. If necessary, check the site data separately in Safari's settings.

## Android with Chrome

1. Open the site over HTTPS in Chrome. In the menu, choose "Add to Home screen" or "Install app". Confirm the installation if it is offered.
2. If only "Create shortcut" is available, it may simply open a tab. Launch the icon while online and check "Hors ligne".
3. To uninstall, delete the public copy first. Hold the icon, then choose "Uninstall" or open the app information. For a simple shortcut, choose "Remove". Site data may remain in Chrome.

## Before the visit

After [preparing offline use](HORS_LIGNE.md), close every window before entering any data and launch the icon again without a network. Check a search, then open a record. If the device is short of space or an update is pending, repeat the check online. Official links need a connection and a confirmation before opening.

The files are saved on the device and come back when the app opens again, unless saving is turned off ([details and limits](DOSSIERS_ENREGISTRES.md)). Safari and the app added to the home screen may have separate storage. To move the files, save a copy in one and open it in the other. Leaving a page does not guarantee that its memory is physically erased. Use the erase commands before leaving a shared device. Uninstalling does not delete PDFs or copies already saved.

## Development checks

The [manifest](../web/manifest.webmanifest) uses relative paths. On the repository's build, the identifier, scope and start address all resolve to `/app/`. The three PNGs come from the [original drawing](ICONE.svg). The touch icon is 180 px, the manifest icons 192 and 512 px. No file identifier appears in the address.

After `CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh`, run `python3 -B tools/check_install.py` with Chromium 159 and Playwright for Python 1.62. The local test checks the paths, dimensions, manifest loading, standalone opening with Chromium's app mode, going back within the interface, simulated system areas and a reduced height during input at a width of 390 px. Opening the ADEME dataset page is intercepted without a request to the site.

Menu labels vary by system. Installation and removal gestures, the native virtual keyboard, notches, the system Back button and the switch to the external browser remain to be checked on a real iPhone and Android phone. The simulation creates no permanent installation.
