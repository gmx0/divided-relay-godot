# Divided Relay

A short solo 2D real-time command game. Two allied crews operate a relay; one is secretly diverting the feed. Charge 12 units before the convoy arrives. When the field log reports an anomaly, send a witness (four seconds without charging), remove a crew immediately, or use the slower independent hand crank. An accusation is final for the run, but the hand crank can still recover a sufficiently early mistake. Pause to weigh the evidence. The field log separates observation from accusation.

## Play

- Open `project.godot` in Godot **4.6.3**, then press F6 on `main.tscn` or F5 to run the project.
- Click the command buttons, or use **Space** to deploy/pause, **W** witness, **A/C** remove Amber/Cyan, **B** hand crank, **R** restart, **Tab** swap case.
- Cases **31** and **32** mirror the evidence and culprit. Restart retains the case; Swap case reruns with the other.
- To play the Web export locally, unzip it and run `python -m http.server 8000` inside the extracted directory, then open `http://localhost:8000/`. Double-clicking the HTML is not supported. The Linux ZIP contains an x86_64 binary; unpack before running.

## Test

```sh
godot --headless --editor --import --quit
godot --headless --script res://tools/smoke.gd
```

Original code, scenario, and drawn interface. The Godot engine notices are included separately. No third-party game assets. Export setup and the engine notice were reused from Lantern Rota; no gameplay code was reused.
