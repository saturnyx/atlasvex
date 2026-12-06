<br><br>
<div align="center">
    <img src="assets/icons/atlasvex.svg" alt="Antaeus Logo" width="15%" style="margin-bottom: -50px;">
</div>
<h1 align="center" style="margin-top: -50px;">Ἄτλαςβεξ</h1>
<p align="center">
    A Simulator for VEX Robots
</p>

# What is Atlasvex?

Atlasvex is a UI and physics engine for [Anchor](https://github.com/saturnyx/anchor), a fork of [Roboscope](https://github.com/vexide/roboscope). It aims to be a powerful simulator that is capable of simulation any robot regardless of design or season, while still remaining simple enough for newer teams to pick up.

# Philosophy

## Build your own Physics Sim

Atlasvex is designed to not constrain the user to any specific robot design. Instead it is meant to encourage prototyping newer designs and code to be tested in the simulator. Robots need not even be designed for VEX v5 Competitions. This is achieved by allowing the user to control the exact output values of peripheral devices via the built in node editor. Thus, there is no part of the app that is considered "pre-made" or "batteries-included".

## Progress

- [x] Anchor/Roboscope Support (In Progress)
- [x] Display Support
- [x] Ports Selector
- [x] Node Editor (In Progress)
- [ ] 2D Physics & Viewport
- [ ] 3D Physics & Viewport
- [ ] Onshape Importer
- [ ] Universal Installer

# FAQ

## User

<details>
<summary>How do I install this app?</summary>

Pre-built binaries can be found in the repository's [releases page](https://github.com/saturnyx/atlasvex/releases/tag/latest).

---

</details>

<details>
<summary>
    My nodes are not linking! Help!
</summary>

You may have created a cycle. When nodes are attempted to connect with each other in such a way that the data flow forms a circle, the app will prevent you from linking the last node.
</details>

<details>
<summary>How do I save or open a simulator setup?</summary>

Use `File/Save As` to save the configured ports, node graph, values, and links to an `.atlas` file. Use `File/Open` to load it later, or pass the file path when launching Atlasvex:

```shell
atlasvex path/to/setup.atlas
```

</details>

## Developer

<details>
    <summary>How do I build this app?</summary>
You can build the app with

```shell
https://github.com/saturnyx/atlasvex.git
cd atlasvex
cargo build --release
```

Note that you need to have a Qt Installation. Hence, I recommend using Linux.

</details>

<details>
<summary>What was this app made with?</summary>

This app's UI uses the [Qt framework](https://www.qt.io/) with QML & QtQuick for performance and elegance. For the backend, it uses the following crates:

- anyhow (error handling)
- petgraph (graph data structures)
- qtbridge (Rust Qt compatibility)
- roboscope-ipc (simulator sdk)

</details>

# AI/LLM Usage

Certain parts of this project were programmed by LLMs, However, these LLMs were strictly monitored throughout the process and all architectural decisions were made by humans.

# Legal

## Licensing

Copyright (C) 2026 Harshal
This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

You should have received a copy of the GNU General Public License
along with this program. If not, see <https://www.gnu.org/licenses/>.

## Relations

1. Neither this project nor its contributors are affiliated to or endorsed by VEX Robotics, Inc or Innovation First International, Inc.
2. This application was not designed to replace VEX Robots, instead it was built to complement programming in VEX Robotics Competitions.
