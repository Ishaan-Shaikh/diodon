# Diodon

Aiming to be the best integrated clipboard manager for the Unity desktop.

⚠️  **Low Maintenance Mode**: This project is in low maintenance mode and only following issues will be addressed:

 * packaging issues, so Diodon will remain in the Debian and Ubuntu repositories
 * Updating of translations
 * Addressing of security issues

For more details read this [blog post](https://esite.ch/2026/07/a-little-bit-about-diodon-and-its-future/).

## Cinnamon Wayland changes

This fork adds a lightweight history window and reliable automatic paste for Cinnamon 6.8 Wayland / XWayland sessions:

- The hotkey opens clipboard history in a normal `Gtk.Window` with a `Gtk.ListBox`, in addition to keeping the indicator's original `Gtk.Menu` history.
- Use Up/Down or `j`/`k` to move through history.
- Press Enter on an item to copy it, close the history window, and paste it automatically when the `instant-paste` setting is enabled and a focused application window can accept input.
- Press Escape to close the history window without copying or pasting.
- History includes Clear, Preferences, and Quit actions.
- Clipboard capture stays on X11/XWayland. On Cinnamon Wayland, paste key events are sent through Cinnamon's compositor-side virtual keyboard so automatic paste reaches both native Wayland and XWayland applications.

## Installing

### Prebuilt .deb packages from GitHub Actions

For Linux Mint Cinnamon, download and install: diodon_*ubuntu26.04*_amd64.deb
Every push builds Debian packages on Ubuntu 24.04 and Ubuntu 26.04 and
uploads them as the `diodon-deb-ubuntu-24.04` and `diodon-deb-ubuntu-26.04`
artifacts. Open the repository's **Actions** tab, select the latest
**Build Debian package** run, and download the artifact matching your system.
Pushing a `v*` tag also attaches both `.deb` files directly to a GitHub
release.

Use the Ubuntu 24.04 package on Ubuntu 24.04 / Linux Mint 22, and the Ubuntu
26.04 package on Ubuntu 26.04 / Linux Mint 27:

    sudo apt install ./diodon_*ubuntu24.04*_amd64.deb
    # or
    sudo apt install ./diodon_*ubuntu26.04*_amd64.deb

GitHub may replace `~` with `.` in release asset filenames, so use a
wildcard or tab completion instead of copying a literal `~` filename.

The package replaces the distribution's `libdiodon0`, `gir1.2-diodon-1.0`,
and `diodon-dev` packages, so `apt` can upgrade cleanly from the distro
version. Restart any running Diodon instance after installation:

    pkill -x diodon

To uninstall it later:

    sudo apt remove diodon

### Official package

For Ubuntu based distributes there is an official [stable PPA](https://launchpad.net/~diodon-team/+archive/stable).

    sudo add-apt-repository ppa:diodon-team/stable
    sudo apt-get update
    sudo apt-get install -y diodon


To install Diodon on other systems download a release tarball from [launchpad](https://launchpad.net/diodon/+download).

## Building

Diodon uses the [Meson](https://mesonbuild.com/) build system.

    git clone https://github.com/diodon-dev/diodon.git && cd diodon
    meson setup builddir && cd builddir
    ninja
    ninja test
    sudo ninja install
    # only needed after the first ninja install
    sudo ldconfig

The unity scope needs to be explicitly enabled if you want to build it

    meson configure -Denable-unity-scope=true

On distributions which do not provide packages for application-indicator
building of the indicator can be disabled by adjusting builddir creation command:

    meson builddir -Ddisable-indicator-plugin=true && cd builddir

For uninstalling type this:

    sudo ninja uninstall

## Plugins

If you would like to write your own Diodon plugin please refer to [the original blog post](http://esite.ch/2011/10/19/writing-a-plugin-for-diodon/). Feel free to add your own plugins to the list below.

|  Plugin                                                  | Description                                        |
| -------------------------------------------------------- | -------------------------------------------------- |
| [Features](https://github.com/RedHatter/diodon-plugins)  | Additional features for the diodon menu.           |
| [Numbers](https://github.com/RedHatter/diodon-plugins)   | Number clipboard menu items.                       |
| [Pop Item](https://github.com/RedHatter/diodon-plugins)  | Pastes and then removes the active clipboard item. |
| [Paste All](https://github.com/RedHatter/diodon-plugins) | Paste all recent items at once                     |
| [Edit](https://github.com/RedHatter/diodon-plugins)      | Prompts to edit the active item.                   |

## Store clipoard items in memory

Diodon uses [Zeitgeist](https://gitlab.freedesktop.org/zeitgeist/zeitgeist) to store clipboard items. Per default Zeitgeist persists all events in a database on the hard disc so it is available after a reboot. If you want to store it to memory you need to set environment variable `ZEITGEIST_DATABASE_PATH` to `:memory:` with a command like the following (might differ depending on your setup):

    echo "ZEITGEIST_DATABASE_PATH=:memory:" >> ~/.pam_environment

## Support

Take part in the discussion or report a bug on the [launchpad](https://bugs.launchpad.net/diodon) page.
