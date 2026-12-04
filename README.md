# Gentoo + Hyprland + Quickshell

Mi Gentoo en un portátil, compilado para su CPU y con un escritorio hecho a mano en Quickshell
(barra, panel lateral, panel inferior, Alt+Tab, vista de ventanas, pantalla de bloqueo y ajustes).

![Barra de Quickshell](capturas/barra.png)
<p align="center"><sub>Barra superior hecha en Quickshell: escritorios, fecha y hora, bluetooth, batería, Wi-Fi y menú de apagado</sub></p>

<p align="center"><img src="capturas/kitty-glxinfo.png" width="600" alt="kitty translúcida con glxinfo"></p>
<p align="center"><sub>kitty translúcida sobre el fondo desenfocado · Intel Iris Xe con Mesa (aceleración por GPU funcionando)</sub></p>

## Sistema

| | |
|---|---|
| **Distro** | Gentoo amd64, perfil `23.0/desktop/systemd` (stable) |
| **Kernel** | `gentoo-kernel-bin` + dracut |
| **Arranque** | GRUB (EFI), en dual boot con Fedora |
| **Sistema de archivos** | btrfs con subvolúmenes `@`, `@home`, `@snapshots` (zstd) + snapper |
| **Compositor** | Hyprland (overlay `hyproverlay`), config en Lua |
| **Escritorio / barra** | Quickshell (QML propio), waybar de reserva |
| **Bloqueo / reposo** | Quickshell (hyprlock de reserva) + hypridle |
| **Terminal** | kitty (fondo transparente) |
| **Lanzador** | rofi |
| **Notificaciones** | mako |
| **Fondos** | awww (también GIFs animados) |
| **Audio** | PipeWire + WirePlumber |
| **Archivos** | Thunar |
| **Fuentes** | JetBrains Mono, Noto, Font Awesome |

**Hardware:** Intel Core i5-1335U (Raptor Lake, 2P+8E) · Intel Iris Xe · 16 GB · NVMe · Wi-Fi Realtek RTL8851BE (`rtw89`)

## Qué hay en este repo

```
config/          → va en ~/.config/
  hypr/          hyprland.lua, hypridle.conf, hyprlock.conf
  quickshell/    todo el escritorio (shell.qml es la entrada)
  waybar/ kitty/ rofi/ mako/ cava/ gtk-3.0/ gtk-4.0/
scripts/         → va en ~/.local/bin/
etc/portage/     make.conf, package.use, package.env, accept_keywords, repos.conf
etc/portage/world.txt   lista de paquetes instalados (@world)
```

### Scripts

| Script | Qué hace |
|---|---|
| `fondos` | Selector de fondos con miniaturas (rofi) y transiciones con awww; `--restaurar`, `--azar` |
| `video-a-fondo` | Convierte un vídeo en GIF animado para usarlo de fondo con awww |
| `mapa-claridad` | Mide lo claro que es el fondo detrás del panel para el "cristal adaptativo" |
| `ver-escritorio` / `recuperar-minimizada` | SUPER+O esconde/devuelve las ventanas; SUPER+SHIFT+H recupera la última minimizada |
| `actualizar-noche` | Actualización desatendida de @world (se lanza con `sudo` en tmux) y apaga al acabar |
| `apagar-al-acabar` | Apaga el PC cuando termina un `emerge` |
| `cmatrix` | cmatrix con el fondo translúcido de kitty |

## Cosas de Gentoo que me encontré

- **GCC no compila con `-march=native` en CPUs híbridas** (núcleos P y E con distinta caché L1):
  falla con `Varying l1-cache-size found` ([bug #915389](https://bugs.gentoo.org/915389)).
  Solución: `etc/portage/env/gcc-cpu-hibrida.conf` con los mismos flags `-m…` que da `native`,
  pero sin los `--param` de caché, aplicado solo a `sys-devel/gcc` con `package.env`.
  Ojo: `-march=alderlake` **no** sirve, activa extensiones (kl, widekl, sgx, pconfig) que esta CPU no tiene.
- **Hyprland ya no está en el árbol oficial** (retirado en 2026): se instala desde el overlay `hyproverlay`.
- **LLVM/Clang** (lo arrastra Mesa) lo instalé del binhost oficial con `emerge -g` para no compilar horas.

## Instalar

No hay instalador: copia lo que quieras a su sitio. Por ejemplo:

```bash
cp -r config/* ~/.config/
cp scripts/* ~/.local/bin/
```

El nombre que sale en el saludo es el de tu usuario (`$USER`); se cambia en `config/quickshell/Tema.qml` (`nombre`).
Los ficheros de `etc/portage/` son de referencia: los flags dependen de la CPU, revísalos antes de copiarlos.
