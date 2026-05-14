# background-way-zig

A lightweight Wayland wallpaper setter written in Zig. Manages your desktop backgrounds and integrates with [`swaybg`](https://github.com/swaywm/swaybg) to display them.

## Features

- Set a specific wallpaper by name
- Set a random wallpaper from your collection
- Restore the last used wallpaper
- List available wallpapers
- Simple JSON configuration
- Automatic release binaries for x86_64 and aarch64 Linux

## Installation

### Using the install script

```bash
curl -fsSL https://raw.githubusercontent.com/DeLsonJabberwo/background-way-zig/master/install.sh | bash
```

Or with a custom prefix:

```bash
PREFIX=/usr/local/bin curl -fsSL https://raw.githubusercontent.com/DeLsonJabberwo/background-way-zig/master/install.sh | bash
```

### Building from source

Requires [Zig](https://ziglang.org/) 0.16.0 or later.

```bash
git clone https://github.com/DeLsonJabberwo/background-way-zig.git
cd background-way-zig
zig build -Doptimize=ReleaseFast
```

The binary will be available at `zig-out/bin/background`.

## Prerequisites

- [`swaybg`](https://github.com/swaywm/swaybg) must be installed and available in your `$PATH`.

## Usage

```
background [image_name]
background <option>
```

### Options

| Option | Description |
|--------|-------------|
| `-c`, `--current` | Set the current wallpaper (default if no args provided) |
| `-r`, `--random` | Set a random wallpaper from the images directory |
| `-l`, `--ls`, `--list` | List all available wallpapers |
| `-h`, `--help` | Show help message |

### Examples

```bash
# Set the last used wallpaper
background

# Set a specific wallpaper by its base name (without extension)
background my-wallpaper

# Set a random wallpaper
background --random

# List all available wallpapers
background --list
```

## Configuration

On first run, a default configuration file is created at:

```
~/.config/background/conf.json
```

### Default config

```json
{
	"images_dir": "/home/<user>/Pictures/Backgrounds"
}
```

You can edit `images_dir` to point to any directory containing your wallpaper images. Supported file types are determined by what `swaybg` can load.

The currently set wallpaper is tracked in:

```
~/.config/background/current.txt
```

## License

This project is open source. See the repository for license details.
