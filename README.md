# Gentoo + Hyprland + Quickshell

Mi Gentoo en un portátil, compilado para su CPU y con un escritorio hecho a mano en Quickshell
(barra, panel lateral, panel inferior, Alt+Tab, vista de ventanas, pantalla de bloqueo y ajustes).

![Barra de Quickshell](capturas/barra.png)
<p align="center"><sub>Barra superior hecha en Quickshell: escritorios, fecha y hora, bluetooth, batería, Wi-Fi y menú de apagado</sub></p>

<p align="center"><img src="capturas/kitty-glxinfo.png" width="600" alt="kitty translúcida con glxinfo"></p>
<p align="center"><sub>kitty translúcida sobre el fondo desenfocado · Intel Iris Xe con Mesa (aceleración por GPU funcionando)</sub></p>

## Capturas

![Escritorio](capturas/escritorio.png)
<p align="center"><sub>Escritorio: reloj grande, fecha y saludo sobre el fondo</sub></p>

| | |
|---|---|
| ![Panel lateral](capturas/panel-lateral.png) | ![Dashboard](capturas/dashboard.png) |
| <sub>Panel lateral (`SUPER+R`)</sub> | <sub>Dashboard (`SUPER+D`)</sub> |
| ![Apps](capturas/inferior-apps.png) | ![Dashboard del panel inferior](capturas/inferior-dashboard.png) |
| <sub>Panel inferior · Apps</sub> | <sub>Panel inferior · Dashboard</sub> |
| ![Control](capturas/inferior-control.png) | ![Tareas](capturas/inferior-tareas.png) |
| <sub>Panel inferior · Control</sub> | <sub>Panel inferior · Tareas</sub> |
| ![Fondo](capturas/inferior-fondo.png) | ![Rendimiento](capturas/inferior-rendimiento.png) |
| <sub>Panel inferior · Fondo</sub> | <sub>Panel inferior · Rendimiento</sub> |
| ![Ajustes](capturas/ajustes.png) | ![Menú de apagado](capturas/menu-apagar.png) |
| <sub>Ajustes · Fondo de pantalla</sub> | <sub>Menú de apagado</sub> |

### Ajustes (`SUPER+I`)

| | |
|---|---|
| ![Ajustes · Pantalla](capturas/ajustes-pantalla.png) | ![Ajustes · Sonido](capturas/ajustes-sonido.png) |
| <sub>Pantalla: brillo, mantener despierto, modo juego y no molestar</sub> | <sub>Sonido: volumen, micrófono y salidas</sub> |
| ![Ajustes · Atajos](capturas/ajustes-atajos.png) | ![Ajustes · Sistema](capturas/ajustes-sistema.png) |
| <sub>Atajos de teclado</sub> | <sub>Información del sistema</sub> |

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

## El escritorio (Quickshell, hecho a mano)

Todo el escritorio es QML propio en [`config/quickshell/`](config/quickshell). Estilo **cristal líquido**: paneles
translúcidos sobre el fondo desenfocado, en gris, negro y blanco.

| Pieza | Qué hace |
|---|---|
| **Barra superior** | Escritorios a la izquierda, fecha y hora en el centro, bluetooth, batería, Wi-Fi y apagado a la derecha. Se esconde en pantalla completa |
| **Panel lateral** | Saludo según la hora, "mantener despierto", apps favoritas, música (MPRIS), captura y accesos rápidos |
| **Panel inferior** | Pestañas: Apps (favoritas + buscador), Dashboard, Control, Tareas, Fondo y Rendimiento |
| **Dashboard** | Perfil, el tiempo (wttr.in), calendario y uso del sistema con medidores circulares |
| **Vista de ventanas** | SUPER+TAB: miniaturas en directo que vuelan desde su sitio a una cuadrícula (estilo Exposé), con búsqueda |
| **Alt+Tab** | Como en GNOME/Windows, por orden de uso reciente |
| **Pantalla de bloqueo** | Propia, con el protocolo seguro de Wayland y contraseña por PAM; reloj grande, fondo desenfocado y uso del sistema |
| **Escritorio** | Reloj grande, saludo, tarjeta de música y estrellas con meteoritos animados |
| **Ajustes** | App propia: fondo, pantalla, sonido, Wi-Fi, Bluetooth, sistema y atajos |
| **Avisos (OSD)** | Volumen y brillo |
| **Cristal adaptativo** | Antes de abrir un panel mide lo claro que es el fondo de detrás (`mapa-claridad`) y oscurece solo esas zonas para que se lea siempre |

## Atajos de teclado

| Atajo | Acción |
|---|---|
| `SUPER` (solo) / `SUPER+SPACE` | Panel inferior en la pestaña Apps |
| `SUPER+Enter` | kitty |
| `SUPER+E` | Thunar |
| `SUPER+TAB` | Vista de ventanas |
| `ALT+TAB` | Cambiar de ventana |
| `SUPER+D` | Dashboard |
| `SUPER+C` | Panel inferior |
| `SUPER+R` | Panel lateral |
| `SUPER+I` | Ajustes |
| `SUPER+W` / `SUPER+SHIFT+W` | Elegir fondo / fondo al azar |
| `SUPER+H` / `SUPER+SHIFT+H` | Minimizar / recuperar la última minimizada |
| `SUPER+O` | Ver escritorio |
| `SUPER+V` | Ventana flotante |
| `SUPER+L` | Bloquear |
| `ALT+F4` | Cerrar ventana |
| `SUPER+1…0` / `SUPER+SHIFT+1…0` | Ir a escritorio / mover ventana |
| `Impr` / `SHIFT+Impr` | Captura de una zona / de toda la pantalla (se copia al portapapeles) |
| `SUPER+M` | Salir de Hyprland |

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
