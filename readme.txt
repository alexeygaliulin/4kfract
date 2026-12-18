4kfract -- how to run it
========================
(readme.html is this same text as a web page, linked from index.html)

4kfract renders escape-time fractals, fractal flames (chaos game), quaternion
Julia sets, DE-raymarched fragments and more, through one LuaJIT + OpenCL
engine.  There are three ways to drive it -- the web form, the .arg launcher,
and the plain command line -- plus sci.lua, the scientific visualiser beside
it.  All of them run the same renderer: cgi-bin/4kfract.lua.

Installed layout: the .lua scripts live in cgi-bin/, and everything is run
from the INSTALLATION ROOT (the folder with this file, index.html and the
.bat files, with cgi-bin/ beside them).


1. What you need
----------------

LuaJIT (the interpreter everything runs on)

  Windows   Nothing to install: luajit.exe SHIPS IN THE INSTALLATION ROOT.
            From a console opened in the root, `luajit.exe' just works.
            For double-click file associations (which do not see a console
            PATH), run once:
                4kfract_findluajit.bat /path
            It finds luajit.exe and puts its folder on your user PATH.

  Linux     Install or build it yourself -- it does not ship:
                sudo apt install luajit            (Debian/Ubuntu)
            or build LuaJIT 2.1 from source:
                git clone https://github.com/LuaJIT/LuaJIT
                cd LuaJIT && make && sudo make install

  macOS     brew install luajit
            or the same source build as Linux (make && sudo make install).

LuaSocket (ONLY for the web UI's local server; nothing else needs it)

  Linux     sudo apt install lua-socket
  macOS     brew install luarocks && luarocks install luasocket
  Windows   precompiled socket.dll + socket/ tree on LUA_CPATH/LUA_PATH
            (4kfract_server.lua prints the exact steps if it is missing).

ffmpeg (OPTIONAL -- a ~10x faster JPEG encoder for chaos/flame output;
without it a pure-Lua encoder is used and everything still works)

  Windows   name it explicitly, e.g.:
                --chaos-jpeg-encoder "C:\util\MP4Tools\bin\ffmpeg.exe"
            (4kfractui.bat already passes this flag -- edit the path there.)
  Linux     sudo apt install ffmpeg     -- found on PATH automatically
  macOS     brew install ffmpeg         -- found on PATH automatically

  The flag works everywhere (--chaos-jpeg-encoder PATH, alias
  --jpeg-encoder); the server passes it to renders it starts through the
  FRACT_CHAOS_JPEG_ENCODER environment variable.


2. The web form (CGI UI)
------------------------

Every flag as a labelled field with its help text beside it; the Scientific
section drives the sci generators from the same page.

  Windows       double-click 4kfractui.bat in the installation root.
                It starts the local server and opens your browser at
                http://127.0.0.1:8765/cgi-bin/4kfract_cgi.lua

  Any platform  luajit cgi-bin/4kfract_launch.lua --web
                The same server line, composed for your layout; the browser
                opens by itself.  Everything after --web reaches the server:
                    --web --port 8900
                    --web --no-browser
                    --web --host 0.0.0.0     (serve the LAN -- see below)

  By hand       luajit cgi-bin/4kfract_server.lua
                from the installation root (that is the line index.html
                shows); --cgi/--www/--outdir/--renderer override the layout.

  From another device (an iPad, a phone, a console's browser): start the
  server with --host 0.0.0.0 and open
  http://<this machine's LAN address>:8765/cgi-bin/4kfract_cgi.lua
  The server is plain HTTP with NO authentication -- keep it on your LAN.

index.html (this page's neighbour) links the form, the navigable help
(help_cgi.lua) and the mode catalogue once the server runs.


3. The .arg launcher
--------------------

An .arg file is a saved command line, one argument per line; the examples/
folder ships full of them.  4kfract_launch.lua runs them.

  Windows   register the association once:  4kfract_arg_assoc.bat
            then double-click any .arg -> the launcher WINDOW opens on it:
            check it, choose render type / resolution / 3D model, render
            detached with a followed log, stop and kill buttons, history.

  Any platform, no window:
      luajit cgi-bin/4kfract_launch.lua --check examples/flame3d.arg
          what the file means: mode, size, imports, the exact command --
          renders nothing.
      luajit cgi-bin/4kfract_launch.lua --run examples/flame3d.arg
          render it now, detached, with a log and a stop file.
      luajit cgi-bin/4kfract_launch.lua --web
          the browser UI (section 2) -- on Linux/macOS this IS the
          launcher's window.

  On Linux/macOS a bare `4kfract_launch.lua FILE.arg' (the double-click
  shape) prints the --check report and names --run and --web.


4. The command line (console / cmd / PowerShell)
------------------------------------------------

The renderer itself.  From the INSTALLATION ROOT:

  Linux / macOS (any POSIX shell):
      luajit cgi-bin/4kfract.lua -args:examples/flame3d.arg
      luajit cgi-bin/4kfract.lua --mandelbrot --width 1920 --height 1080
      luajit cgi-bin/4kfract.lua --help
      PATH note: if luajit is built but not installed,
          export PATH=/path/to/LuaJIT/src:$PATH

  Windows cmd.exe:
      luajit.exe cgi-bin\4kfract.lua -args:examples\flame3d.arg
      (luajit.exe is in the root, so this works as-is from the root.
       From elsewhere: call 4kfract_findluajit.bat first, or
           set PATH=C:\path\to\4kfract;%PATH%
       Quote any formula containing ^ -- cmd eats carets outside quotes.)

  Windows PowerShell:
      .\luajit.exe cgi-bin\4kfract.lua -args:examples\flame3d.arg
      ($env:PATH = "C:\path\to\4kfract;$env:PATH" to drop the .\ prefix.
       PowerShell parses --flags itself sometimes; when a complex argument
       misbehaves, quote it, or put --% before the arguments to pass the
       rest verbatim.)

  Everything after -args:FILE on the command line wins over the file, so a
  size or quality can be changed without editing it.  --help <topic> opens
  one of 44 help sections; --examples prints runnable lines; the same help
  is navigable in the browser once the server runs (help_cgi.lua).


5. The modes, in one breath
---------------------------

The full catalogue -- one card per mode with the selecting flag highlighted
and an "open in form" link -- is index.html; so is the CONVERSION table
(what imports: .flame, .chaos, .frm/.par, .kfr/.kfp, .xpf, FAE JSON,
gradients ...) and the VIDEO and MORPH cards.  The flags asked after most:

  --mandelbrot / --julia
      Escape-time.  --julia fixes the constant: z0 = the pixel, c set by
      --cre X / --cim X.  With --loop N the c constant orbits a circle --
      the classic Julia rotation animation, N frames.

  The chaos game / fractal flames
      One chaos engine behind the flame, chaos, JWildfire and Electric
      Sheep sections.  --flame-import FILE.flame reads an Apophysis /
      flam3 / JWildfire .flame (affines, weights, colours, palette, post,
      xaos matrix, symmetry); a `*' in FILE makes it a pattern list.  The
      --chaos-* flags drive the same engine directly.

  Imports, and --import-dir PATH  (alias --fractal-dir)
      The folder a bare file name in ANY import flag is looked up in -- a
      flame, a .frm, a palette, a texture.  REPEATABLE: every folder given
      is searched in order; the path as typed is still tried first.
      Example:  -import-dir:flames -import-dir:examples

  --qjulia
      The QJulia 4D renderer: quaternion Julia sets, raymarched, with its
      own camera / light / march flags (--help qjulia).

  --frag FILE.frag
      A Fragmentarium (FragM) 3D fragment: its GLSL DE() (and init()) is
      translated to OpenCL and marched by the --qjulia renderer; the
      preset's camera, Detail, MaxRaySteps and orbit-trap colouring come
      along.  (--help frag; worked examples ship in examples/.)

  --display-3d
      The OpenGL viewport on a render: the per-pixel heightmap as a lit,
      textured mesh with a perspective camera, and the stage models
      (solid / hybrid / solidcam / composite / fused) as they build.
      Drag and arrow keys orbit, S saves a screenshot, 6 runs the 360
      turntable capture, F1 lists every key.  Windows, and Linux since
      u996 (X11).  (--help display)

  Video, loops, morphs
      --loop N renders frame batches (Julia rotation); --fn-loop cycles
      the FN functions; --palette-loop renders once per palette; flame
      animation and morphing have their own flags (--help loop, and the
      video / morph cards on index.html).

6. sci.lua -- the Scientific modes
----------------------------------

sci.lua is a separate tool beside the fractal engine: the true field of a
formula (domain colouring, heatmaps, 3D surfaces, CSV/VTK export), a shelf
of scientific generators, spirograph curves, and creature formulas.  Same
interpreter, same folder, its own --help:

      luajit cgi-bin/sci.lua --help          the topic list
      luajit cgi-bin/sci.lua --help modes    which of the five run modes wins

  The five run modes, first match wins:
      --spiro-present    real-time window, a curve drawn live
      --bio SHAPE        fit a biological outline, render it as a curve
      --yuru "TWEET"     convert a yuruyurau tweet formula, then render
      --gen NAME         a scientific generator (spirograph is one)
      (none of these)    the scientific field visualiser -- the default

  Examples (from its own help):
      luajit cgi-bin/sci.lua "z^2+c" --viz heatmap --out mandel
      luajit cgi-bin/sci.lua --gen attractor --name lorenz --out lorenz
      luajit cgi-bin/sci.lua --gen spirograph --name koi --out koi
      luajit cgi-bin/sci.lua --bio fish --bio-harmonics 20 --out fish
      luajit cgi-bin/sci.lua --gen spirograph --name medusa --spiro-present

  Generators (--gen; each has presets and its own parameters -- see
  --help generators):  attractor, basin, biomol, chladni, crystallize,
  digit, interference, lyapunov, molecule, orbital, pascal, percolation,
  plsystem, quasicrystal, rd (reaction-diffusion), sandpile, snowflake,
  spirograph, spirolateral, venation, wulff.

  science.html (beside index.html, needs no server) puts every generator
  beside the same mathematics done in a fractal mode.  The web form's
  Scientific section runs these from the browser too.


7. The help, and where to go back to
------------------------------------

Every flag in the renderer has a help entry, reachable four ways:

  Terminal        luajit cgi-bin/4kfract.lua --help
                  luajit cgi-bin/4kfract.lua --help <topic>   (44 sections:
                  chaos, flame, raytrace, display, qjulia, frag, grow, ...)
                  luajit cgi-bin/4kfract.lua --help <flag>    one entry
                  luajit cgi-bin/4kfract.lua --examples       runnable lines

  In the browser  http://127.0.0.1:8765/cgi-bin/help_cgi.lua
                  the same help with a table of contents, a jump list per
                  section, one anchor per flag and a search box; &raw=1 on
                  any URL gives the exact bytes --help would print.  (The
                  server from section 2 must be running.)

  On the form     http://127.0.0.1:8765/cgi-bin/4kfract_cgi.lua
                  every field carries its help text beside it, and each
                  field's flag chip links to that flag's full entry.

  sci.lua         has its own:  luajit cgi-bin/sci.lua --help

index.html in the installation root is the front door: it starts from the
form, the navigable help and the mode catalogue, and links science.html and
this file (readme.html is this text as a page).


8. Where things land
--------------------

Renders started from the web form or the launcher go to the fractals/
folder in the installation root (created if missing), each with its log and
a saved .arg of the exact run.  Command-line renders write where --outdir
says, or the current folder.  The launcher's own files (renders.ini, run
logs, job files) stay in the directory you started it in.
