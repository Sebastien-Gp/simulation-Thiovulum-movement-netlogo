;; global variable  slow-count, medium-count, fast-count give number of each subgroup of agents
globals [
  tick-counter
  current-dir-x
  current-dir-y
  slow-count
  medium-count
  fast-count
]


;; turtles properties
turtles-own [
  flockmates ;; nearby bacteria used for collective behavior
  nearest-neighbor ;; the closest agent (used to prevent collisions/separation)
  found-sulfure ;; Boolean: true if the bacterium has detected/entered a sulfide zone
  target-patch ;; Objective patch the bacterium is currently aiming for
  speed ;; Movement step size unique to each agent subgroup
  subgroup ;; Category label ("slow", "medium", or "fast")
]
;; patch properties
patches-own [
  densité-sulfure ;; Local chemical concentration (0 or 255)
  which-source ;; ID (1, 2, or 3) identifying which source center this patch belongs to
  centre-x ;; x-coordinate of the associated source center
  centre-y ;; y-coordinate of the associated source center
]

to INITIALISE
  clear-all
  setup-patches ;; Generates the 3 chemical source zones
  set slow-count 0
  set medium-count 0
  set fast-count 0

  ;; Create the initial population (900 agents)
  create-turtles 900 [
    set color 115
    set shape "bacteria"
    set size 1
    setxy random-xcor random-ycor
    set flockmates no-turtles
    set found-sulfure false
    set target-patch nobody
    set speed 0
    set subgroup ""  ;; sous-groupe par défaut
  ]

  ;; Divide bacteria into 3 subgroups with different speeds

  let slow-turtles n-of 300 turtles
  ask slow-turtles [
    set speed 0.5
    set subgroup "slow"
    set color blue  ;; couleur des tortues lentes
  ]

  let remaining-turtles1 turtles with [subgroup = ""]
  let medium-turtles n-of 300 remaining-turtles1
  ask medium-turtles [
    set speed 1
    set subgroup "medium"
    set color green  ;; couleur des tortues moyennes
  ]

  let remaining-turtles2 turtles with [subgroup = ""]
  let fast-turtles remaining-turtles2
  ask fast-turtles [
    set speed 1.5
    set subgroup "fast"
    set color red  ;; couleur des tortues rapides
  ]

;; Initialize random starting current direction
  reset-ticks
  set current-dir-x random 2 - 1
  set current-dir-y random 2 - 1
end

;; Role: Defines 3 circular zones where sulfide density is high.
;; Visuals: Patch color scales based on distance to center (radius).
to setup-patches
  let centre-x1 0
  let centre-y1 10
  let centre-x2 -10
  let centre-y2 -10
  let centre-x3 10
  let centre-y3 -10

  ask patches [
    ;; Source 1 definition and logic: Calculate Euclidean distance
    let rayon1 sqrt((pxcor - centre-x1) ^ 2 + (pycor - centre-y1) ^ 2)
    if source-size-1 > 0 [
      if rayon1 <= source-size-1 [
        let densité1 255 * (1 - rayon1 / source-size-1)
        set densité-sulfure 255
        set pcolor scale-color yellow densité1 255 0
        set which-source 1
        set centre-x centre-x1
        set centre-y centre-y1
      ]
    ]

    ;; Source 2 definition and logic
    let rayon2 sqrt((pxcor - centre-x2) ^ 2 + (pycor - centre-y2) ^ 2)
    if source-size-2 > 0 [
      if rayon2 <= source-size-2 [
        let densité2 255 * (1 - rayon2 / source-size-2)
        set densité-sulfure 255
        set pcolor scale-color yellow densité2 255 0
        set which-source 2
        set centre-x centre-x2
        set centre-y centre-y2
      ]
    ]

    ;; Source 3 definition and logic
    let rayon3 sqrt((pxcor - centre-x3) ^ 2 + (pycor - centre-y3) ^ 2)
    if source-size-3 > 0 [
      if rayon3 <= source-size-3 [
        let densité3 255 * (1 - rayon3 / source-size-3)
        set densité-sulfure 255
        set pcolor scale-color yellow densité3 255 0
        set which-source 3
        set centre-x centre-x3
        set centre-y centre-y3
      ]
    ]

    if densité-sulfure = 0 [
      set pcolor white
    ]
  ]
end

;; --- Main Simulation loop ---

to go
  ask turtles [
    flock ;; Executes Boids-like rules (align, cohere, separate)

    ;; Search logic: if not in sulfide, look for the nearest source
    if not found-sulfure [
      move-towards-sulfure
    ]

    ;; Maintenance logic: if in sulfide, ensure the agent stays within the zone
    if found-sulfure [
      if target-patch != nobody [
        let patch_actuel patch-here
        let test 1
        ask patch_actuel [
          if densité-sulfure = 0 [
            set test 0
          ]
        ]

        ifelse test = 0 [
          set found-sulfure false
          set target-patch nobody
        ] [
          wander ;; Erratic movement within the high-concentration zone
        ]
      ]
    ]
  ]

  ;; Actual movement execution (repeated 3 times for visual smoothness)
  repeat 3 [
    ask turtles [
      if not found-sulfure [
        fd speed
      ]
    ]
    display
  ]
;; Update marine current direction every 50 ticks
  if tick-counter mod 50 = 0 [
    set current-dir-x random 3 - 1
    set current-dir-y random 3 - 1
  ]
;; Apply current force only during a short window (5 ticks per cycle)
  if tick-counter mod 50 < 5 [
    apply-current
  ]

  set tick-counter tick-counter + 1
  update-plots
  count-sulfure-turtles ;; Refresh global statistical counts
  tick
end

;; --- Flocking system ---
to flock
  find-flockmates ;; Identify neighbors within 'vision' radius
  if any? flockmates [
    find-nearest-neighbor
    ifelse distance nearest-neighbor < minimum-separation [
      separate ;; Too close: steer away to avoid collision
    ] [
      align ;; Align heading with neighbors
      cohere ;; Steer towards the average position of neighbors
    ]
  ]
end

;; Identifies other agents within the 'vision' radius to form a local social group
to find-flockmates
  set flockmates other turtles in-radius vision
end

;; Pinpoints the single closest agent within the flock to check for potential collisions
to find-nearest-neighbor
  set nearest-neighbor min-one-of flockmates [distance myself]
end

;; Steers the bacterium away from its closest neighbor to maintain personal space
to separate
  turn-away ([heading] of nearest-neighbor) max-separate-turn
end

;; Adjusts the bacterium's direction to match the average heading of its neighbors
to align
  turn-towards average-flockmate-heading max-align-turn
end

;; Calculates the mean orientation of the group using vector addition (sum of dx and dy)
to-report average-flockmate-heading
  let x-component sum [dx] of flockmates
  let y-component sum [dy] of flockmates
  ifelse x-component = 0 and y-component = 0 [
    report heading
  ] [
    report atan x-component y-component
  ]
end

to cohere
  turn-towards average-heading-towards-flockmates max-cohere-turn
end

to-report average-heading-towards-flockmates
  let x-component mean [sin (towards myself + 180)] of flockmates
  let y-component mean [cos (towards myself + 180)] of flockmates
  ifelse x-component = 0 and y-component = 0 [
    report heading
  ] [
    report atan x-component y-component
  ]
end

to turn-towards [new-heading max-turn]
  turn-at-most (subtract-headings new-heading heading) max-turn
end

to turn-away [new-heading max-turn]
  turn-at-most (subtract-headings heading new-heading) max-turn
end

to turn-at-most [turn max-turn]
  ifelse abs turn > max-turn [
    ifelse turn > 0 [
      rt max-turn
    ] [
      lt max-turn
    ]
  ] [
    rt turn
  ]
end
;; --- Chemotaxis functions ---

;; Role: Directs the bacterium towards the nearest or densest sulfide patch
to move-towards-sulfure
  ifelse [densité-sulfure] of patch-here = 0 [ ;; Case: Outside zone - find the geographically nearest sulfide patch
    let selected-source min-one-of (patches with [densité-sulfure > 0]) [distance myself]
    ifelse selected-source != nobody and not any? turtles-on selected-source [
      face selected-source
      set found-sulfure true
      set target-patch selected-source

      ;; Refinement: Check for a denser patch nearby to improve gradient climbing
      let best-patch max-one-of patches in-radius 3 with [densité-sulfure > 0] [densité-sulfure]
      if best-patch != nobody and best-patch != selected-source [
        set selected-source best-patch
        face selected-source
        set target-patch selected-source
      ]
    ] [
      set found-sulfure false
    ]
  ] [
    ;; Case: Already inside - look for the densest point in a wider radius
    let selected-source patch-here
    face selected-source
    set found-sulfure true
    set target-patch selected-source

    let best-patch max-one-of patches in-radius 9 with [densité-sulfure > 0] [densité-sulfure]
    if best-patch != nobody and best-patch != selected-source [
      set selected-source best-patch
      face selected-source
      set target-patch selected-source
    ]
  ]
end

;; Role: Simulates erratic swimming inside a source to remain aggregated
to wander
   fd speed

;; Boundary avoidance: if an empty patch is detected at 0.001 distance, turn back
  if any? patches in-radius 0.001 with [densité-sulfure = 0] [
    let no-sulfure-patch one-of patches in-radius 0.001 with [densité-sulfure = 0]
    let away-heading subtract-headings (towards no-sulfure-patch) 180
    set heading away-heading
  ]

  if any? flockmates [
    separate
  ]
end


;; Role: Forced passive displacement by water flow.
;; Note: This modifies position without changing the agent's internal heading.
to apply-current
  ask turtles [
    let new-ycor ycor - (current-dir-y * current-strength)
    if new-ycor < min-pycor [ set new-ycor min-pycor ]
    if new-ycor > max-pycor [ set new-ycor max-pycor ]
    set ycor new-ycor

    let new-xcor xcor - (current-dir-x * current-strength)
    if new-xcor < min-pxcor [ set new-xcor min-pxcor ]
    if new-xcor > max-pxcor [ set new-xcor max-pxcor ]
    set xcor new-xcor
  ]
end
;; Role: Updates statistical counts for UI plots and monitors
to count-sulfure-turtles
  set slow-count count turtles with [subgroup = "slow" and found-sulfure]
  set medium-count count turtles with [subgroup = "medium" and found-sulfure]
  set fast-count count turtles with [subgroup = "fast" and found-sulfure]
end
@#$#@#$#@
GRAPHICS-WINDOW
210
10
728
529
-1
-1
10.0
1
10
1
1
1
0
0
0
1
-25
25
-25
25
1
1
1
ticks
30.0

SLIDER
19
129
192
162
minimum-separation
minimum-separation
0
50
5.0
1
1
patches
HORIZONTAL

SLIDER
21
172
193
205
vision
vision
0
20
5.0
1
1
Patches
HORIZONTAL

SLIDER
21
215
193
248
max-separate-turn
max-separate-turn
0
20
13.0
0.25
1
degrees
HORIZONTAL

SLIDER
20
258
193
291
max-align-turn
max-align-turn
0
20
14.5
0.25
1
degrees
HORIZONTAL

SLIDER
21
301
193
334
max-cohere-turn
max-cohere-turn
0
20
9.5
0.25
1
degrees
HORIZONTAL

BUTTON
14
40
109
73
NIL
INITIALISE
NIL
1
T
OBSERVER
NIL
NIL
NIL
NIL
1

BUTTON
127
39
190
72
NIL
Go
T
1
T
OBSERVER
NIL
NIL
NIL
NIL
1

SLIDER
22
343
194
376
current-strength
current-strength
0
10
4.2
0.1
1
NIL
HORIZONTAL

SLIDER
753
32
925
65
source-size-1
source-size-1
0
10
3.2
0.2
1
NIL
HORIZONTAL

SLIDER
753
73
925
106
source-size-2
source-size-2
0
10
6.2
0.2
1
NIL
HORIZONTAL

SLIDER
755
114
927
147
source-size-3
source-size-3
0
10
2.2
0.2
1
NIL
HORIZONTAL

MONITOR
954
18
1119
59
slow-count
count turtles with [subgroup = \"slow\" and found-sulfure]
0
1
10

MONITOR
954
67
1123
108
medium-count 
count turtles with [subgroup = \"medium\" and found-sulfure]
0
1
10

MONITOR
954
115
1119
156
fast-count
count turtles with [subgroup = \"fast\" and found-sulfure]
0
1
10

PLOT
810
161
1290
500
Turtles on Sulfide Source 
time
Number of turtles 
0.0
2000.0
0.0
500.0
true
true
"" ""
PENS
"slow" 1.0 0 -13345367 true "" "plot count turtles with [subgroup = \"slow\" and found-sulfure]\n"
"medium" 1.0 0 -11085214 true "" "plot count turtles with [subgroup = \"medium\" and found-sulfure]\n"
"fast" 1.0 0 -2674135 true "" "plot count turtles with [subgroup = \"fast\" and found-sulfure]"

@#$#@#$#@
## BACTERIA MOVEMENT SIMULATION  


### PURPOSE 
 
This simulation models the movement of Thiovulum bacteria in an environment with sulfide sources. The bacteria move towards the sulfide sources, gather around the center, and wander within the sulfide-rich patches. The simulation aims to understand the collective behavior of these bacteria in response to sulfide gradients and the influence of current flows.


## HOW IT WORKS

### **Initialization**:
   - The environment is set up with multiple sulfide sources.
   - Bacteria are created and randomly placed in the environment.
   - Sulfide density decreases with distance from each source center.

### **Bacteria Behavior**:
   - **Moving Towards Sulfide**: Bacteria move towards the nearest sulfide source if they haven't found one yet.
   - **Wandering**: Once a bacterium finds a sulfide source, it moves towards the center and then wanders within the sulfide-rich area.
   - **Avoiding Non-Sulfide Areas**: Bacteria avoid patches with zero sulfide density by moving in the opposite direction.

### **Environmental Dynamics**:
   - The environment includes current flows that affect bacteria movement periodically.


## HOW TO USE IT

 **Setup**:
   - Adjust the parameters using the sliders before initializing the environment. Ensure the parameters are set correctly for the initial setup.
   - Click the "Setup" button to initialize the environment and bacteria.
 **Run the Simulation**:
   - Click the "Go" button to start the simulation.
   - Observe the bacteria's behavior as they move towards sulfide sources and react to the current flows.


## THINGS TO NOTICE

- Observe how bacteria aggregate around sulfide sources.
- Notice the movement patterns as bacteria avoid patches with no sulfide.
- Watch how the current flow affects the bacteria's movement.
- Pay attention to the graphs showing the number of bacteria on the sources over time and how these numbers change in real time.
- Observe the counters indicating the number of bacteria on each sulfide source and how they update in real time.
- Notice how the behavior of the bacteria changes based on the size of the sulfide sources.

## THINGS TO TRY

- Experiment with different initial placements of bacteria.
- Change the intensity and radius of the sulfide sources.
- Experiment with adjusting the sliders to see how changes in parameters affect the group behavior of the bacteria.
- Try modifying the initial conditions and observe how they impact the bacteria's ability to find and aggregate around sulfide sources.
- Notice the effect of different current strengths and directions on the movement patterns of the bacteria.
- Modify the initial number of bacteria to see how it affects the group behavior and overall dynamics of the simulation.


## EXTENDING THE MODEL

- Consider modifying the code to allow for a different number of sulfide sources. Experiment with adding or removing sources and observe the resulting changes in the bacteria's behavior and distribution.
- Implement additional environmental factors that might influence the bacteria, such as varying sulfide concentration gradients or introducing obstacles.
- Add more behavior rules for bacteria interaction.
- Include additional chemical gradients to see how bacteria respond to multiple stimuli.
- Modify the marine flow to have a  continuous vector fields to better replicate the fluid-structure damping



## NETLOGO FEATURES

The model makes extensive use of agentsets to manage interactions between bacteria (turtles) and their environment (patches). Each bacteria has its own variables, such as "found-sulfure" and "target-patch", which are used to track their state and goals.

Procedures like "move-towards-sulfure", "wander", and "flock" encapsulate complex behaviors, including group coordination and response to environmental stimuli.

The model dynamically colors patches based on the sulfide concentration using "scale-color", providing a visual representation of the sulfide gradient.

The model simulates water currents affecting bacteria movement by periodically updating "current-dir-x" and "current-dir-y", and applying these currents to bacteria using "apply-current".

To handle the lack of direct support for some behaviors, custom procedures were created to mimic realistic bacterial movement and interaction patterns. For example, the "wander" procedure includes logic to ensure bacteria stay within sulfide-rich areas and avoid patches with no sulfide.

## RELATED MODELS


- "Ants" model in NetLogo which shows similar agent-based movement and aggregation.
- "Flocking" model for observing collective movement behavior.


## CREDITS AND REFERENCES

This model was created by Zohra MARIE on supervision of S. REGIS and O. GROS
It was inspired by studies on bacterial chemotaxis and agent-based modeling.
For further reading, refer to [Relevant Articles or Papers].
@#$#@#$#@
default
true
0
Polygon -7500403 true true 150 5 40 250 150 205 260 250

airplane
true
0
Polygon -7500403 true true 150 0 135 15 120 60 120 105 15 165 15 195 120 180 135 240 105 270 120 285 150 270 180 285 210 270 165 240 180 180 285 195 285 165 180 105 180 60 165 15

arrow
true
0
Polygon -7500403 true true 150 0 0 150 105 150 105 293 195 293 195 150 300 150

bacteria
true
0
Polygon -7500403 true true 150 30 150 30 120 45 90 90 75 135 75 180 90 225 120 270 150 285 180 270 210 225 225 180 225 135 210 90 180 45 150 30 150 30 150 30

bacteria 
true
0

box
false
0
Polygon -7500403 true true 150 285 285 225 285 75 150 135
Polygon -7500403 true true 150 135 15 75 150 15 285 75
Polygon -7500403 true true 15 75 15 225 150 285 150 135
Line -16777216 false 150 285 150 135
Line -16777216 false 150 135 15 75
Line -16777216 false 150 135 285 75

bug
true
0
Circle -7500403 true true 96 182 108
Circle -7500403 true true 110 127 80
Circle -7500403 true true 110 75 80
Line -7500403 true 150 100 80 30
Line -7500403 true 150 100 220 30

butterfly
true
0
Polygon -7500403 true true 150 165 209 199 225 225 225 255 195 270 165 255 150 240
Polygon -7500403 true true 150 165 89 198 75 225 75 255 105 270 135 255 150 240
Polygon -7500403 true true 139 148 100 105 55 90 25 90 10 105 10 135 25 180 40 195 85 194 139 163
Polygon -7500403 true true 162 150 200 105 245 90 275 90 290 105 290 135 275 180 260 195 215 195 162 165
Polygon -16777216 true false 150 255 135 225 120 150 135 120 150 105 165 120 180 150 165 225
Circle -16777216 true false 135 90 30
Line -16777216 false 150 105 195 60
Line -16777216 false 150 105 105 60

car
false
0
Polygon -7500403 true true 300 180 279 164 261 144 240 135 226 132 213 106 203 84 185 63 159 50 135 50 75 60 0 150 0 165 0 225 300 225 300 180
Circle -16777216 true false 180 180 90
Circle -16777216 true false 30 180 90
Polygon -16777216 true false 162 80 132 78 134 135 209 135 194 105 189 96 180 89
Circle -7500403 true true 47 195 58
Circle -7500403 true true 195 195 58

circle
false
0
Circle -7500403 true true 0 0 300

circle 2
false
0
Circle -7500403 true true 0 0 300
Circle -16777216 true false 30 30 240

cow
false
0
Polygon -7500403 true true 200 193 197 249 179 249 177 196 166 187 140 189 93 191 78 179 72 211 49 209 48 181 37 149 25 120 25 89 45 72 103 84 179 75 198 76 252 64 272 81 293 103 285 121 255 121 242 118 224 167
Polygon -7500403 true true 73 210 86 251 62 249 48 208
Polygon -7500403 true true 25 114 16 195 9 204 23 213 25 200 39 123

cylinder
false
0
Circle -7500403 true true 0 0 300

dot
false
0
Circle -7500403 true true 90 90 120

face happy
false
0
Circle -7500403 true true 8 8 285
Circle -16777216 true false 60 75 60
Circle -16777216 true false 180 75 60
Polygon -16777216 true false 150 255 90 239 62 213 47 191 67 179 90 203 109 218 150 225 192 218 210 203 227 181 251 194 236 217 212 240

face neutral
false
0
Circle -7500403 true true 8 7 285
Circle -16777216 true false 60 75 60
Circle -16777216 true false 180 75 60
Rectangle -16777216 true false 60 195 240 225

face sad
false
0
Circle -7500403 true true 8 8 285
Circle -16777216 true false 60 75 60
Circle -16777216 true false 180 75 60
Polygon -16777216 true false 150 168 90 184 62 210 47 232 67 244 90 220 109 205 150 198 192 205 210 220 227 242 251 229 236 206 212 183

fish
false
0
Polygon -1 true false 44 131 21 87 15 86 0 120 15 150 0 180 13 214 20 212 45 166
Polygon -1 true false 135 195 119 235 95 218 76 210 46 204 60 165
Polygon -1 true false 75 45 83 77 71 103 86 114 166 78 135 60
Polygon -7500403 true true 30 136 151 77 226 81 280 119 292 146 292 160 287 170 270 195 195 210 151 212 30 166
Circle -16777216 true false 215 106 30

flag
false
0
Rectangle -7500403 true true 60 15 75 300
Polygon -7500403 true true 90 150 270 90 90 30
Line -7500403 true 75 135 90 135
Line -7500403 true 75 45 90 45

flower
false
0
Polygon -10899396 true false 135 120 165 165 180 210 180 240 150 300 165 300 195 240 195 195 165 135
Circle -7500403 true true 85 132 38
Circle -7500403 true true 130 147 38
Circle -7500403 true true 192 85 38
Circle -7500403 true true 85 40 38
Circle -7500403 true true 177 40 38
Circle -7500403 true true 177 132 38
Circle -7500403 true true 70 85 38
Circle -7500403 true true 130 25 38
Circle -7500403 true true 96 51 108
Circle -16777216 true false 113 68 74
Polygon -10899396 true false 189 233 219 188 249 173 279 188 234 218
Polygon -10899396 true false 180 255 150 210 105 210 75 240 135 240

house
false
0
Rectangle -7500403 true true 45 120 255 285
Rectangle -16777216 true false 120 210 180 285
Polygon -7500403 true true 15 120 150 15 285 120
Line -16777216 false 30 120 270 120

leaf
false
0
Polygon -7500403 true true 150 210 135 195 120 210 60 210 30 195 60 180 60 165 15 135 30 120 15 105 40 104 45 90 60 90 90 105 105 120 120 120 105 60 120 60 135 30 150 15 165 30 180 60 195 60 180 120 195 120 210 105 240 90 255 90 263 104 285 105 270 120 285 135 240 165 240 180 270 195 240 210 180 210 165 195
Polygon -7500403 true true 135 195 135 240 120 255 105 255 105 285 135 285 165 240 165 195

line
true
0
Line -7500403 true 150 0 150 300

line half
true
0
Line -7500403 true 150 0 150 150

pentagon
false
0
Polygon -7500403 true true 150 15 15 120 60 285 240 285 285 120

person
false
0
Circle -7500403 true true 110 5 80
Polygon -7500403 true true 105 90 120 195 90 285 105 300 135 300 150 225 165 300 195 300 210 285 180 195 195 90
Rectangle -7500403 true true 127 79 172 94
Polygon -7500403 true true 195 90 240 150 225 180 165 105
Polygon -7500403 true true 105 90 60 150 75 180 135 105

plant
false
0
Rectangle -7500403 true true 135 90 165 300
Polygon -7500403 true true 135 255 90 210 45 195 75 255 135 285
Polygon -7500403 true true 165 255 210 210 255 195 225 255 165 285
Polygon -7500403 true true 135 180 90 135 45 120 75 180 135 210
Polygon -7500403 true true 165 180 165 210 225 180 255 120 210 135
Polygon -7500403 true true 135 105 90 60 45 45 75 105 135 135
Polygon -7500403 true true 165 105 165 135 225 105 255 45 210 60
Polygon -7500403 true true 135 90 120 45 150 15 180 45 165 90

sheep
false
15
Circle -1 true true 203 65 88
Circle -1 true true 70 65 162
Circle -1 true true 150 105 120
Polygon -7500403 true false 218 120 240 165 255 165 278 120
Circle -7500403 true false 214 72 67
Rectangle -1 true true 164 223 179 298
Polygon -1 true true 45 285 30 285 30 240 15 195 45 210
Circle -1 true true 3 83 150
Rectangle -1 true true 65 221 80 296
Polygon -1 true true 195 285 210 285 210 240 240 210 195 210
Polygon -7500403 true false 276 85 285 105 302 99 294 83
Polygon -7500403 true false 219 85 210 105 193 99 201 83

square
false
0
Rectangle -7500403 true true 30 30 270 270

square 2
false
0
Rectangle -7500403 true true 30 30 270 270
Rectangle -16777216 true false 60 60 240 240

star
false
0
Polygon -7500403 true true 151 1 185 108 298 108 207 175 242 282 151 216 59 282 94 175 3 108 116 108

target
false
0
Circle -7500403 true true 0 0 300
Circle -16777216 true false 30 30 240
Circle -7500403 true true 60 60 180
Circle -16777216 true false 90 90 120
Circle -7500403 true true 120 120 60

tree
false
0
Circle -7500403 true true 118 3 94
Rectangle -6459832 true false 120 195 180 300
Circle -7500403 true true 65 21 108
Circle -7500403 true true 116 41 127
Circle -7500403 true true 45 90 120
Circle -7500403 true true 104 74 152

triangle
false
0
Polygon -7500403 true true 150 30 15 255 285 255

triangle 2
false
0
Polygon -7500403 true true 150 30 15 255 285 255
Polygon -16777216 true false 151 99 225 223 75 224

truck
false
0
Rectangle -7500403 true true 4 45 195 187
Polygon -7500403 true true 296 193 296 150 259 134 244 104 208 104 207 194
Rectangle -1 true false 195 60 195 105
Polygon -16777216 true false 238 112 252 141 219 141 218 112
Circle -16777216 true false 234 174 42
Rectangle -7500403 true true 181 185 214 194
Circle -16777216 true false 144 174 42
Circle -16777216 true false 24 174 42
Circle -7500403 false true 24 174 42
Circle -7500403 false true 144 174 42
Circle -7500403 false true 234 174 42

turtle
true
0
Polygon -10899396 true false 215 204 240 233 246 254 228 266 215 252 193 210
Polygon -10899396 true false 195 90 225 75 245 75 260 89 269 108 261 124 240 105 225 105 210 105
Polygon -10899396 true false 105 90 75 75 55 75 40 89 31 108 39 124 60 105 75 105 90 105
Polygon -10899396 true false 132 85 134 64 107 51 108 17 150 2 192 18 192 52 169 65 172 87
Polygon -10899396 true false 85 204 60 233 54 254 72 266 85 252 107 210
Polygon -7500403 true true 119 75 179 75 209 101 224 135 220 225 175 261 128 261 81 224 74 135 88 99

wheel
false
0
Circle -7500403 true true 3 3 294
Circle -16777216 true false 30 30 240
Line -7500403 true 150 285 150 15
Line -7500403 true 15 150 285 150
Circle -7500403 true true 120 120 60
Line -7500403 true 216 40 79 269
Line -7500403 true 40 84 269 221
Line -7500403 true 40 216 269 79
Line -7500403 true 84 40 221 269

wolf
false
0
Polygon -16777216 true false 253 133 245 131 245 133
Polygon -7500403 true true 2 194 13 197 30 191 38 193 38 205 20 226 20 257 27 265 38 266 40 260 31 253 31 230 60 206 68 198 75 209 66 228 65 243 82 261 84 268 100 267 103 261 77 239 79 231 100 207 98 196 119 201 143 202 160 195 166 210 172 213 173 238 167 251 160 248 154 265 169 264 178 247 186 240 198 260 200 271 217 271 219 262 207 258 195 230 192 198 210 184 227 164 242 144 259 145 284 151 277 141 293 140 299 134 297 127 273 119 270 105
Polygon -7500403 true true -1 195 14 180 36 166 40 153 53 140 82 131 134 133 159 126 188 115 227 108 236 102 238 98 268 86 269 92 281 87 269 103 269 113

x
false
0
Polygon -7500403 true true 270 75 225 30 30 225 75 270
Polygon -7500403 true true 30 75 75 30 270 225 225 270
@#$#@#$#@
NetLogo 6.4.0
@#$#@#$#@
@#$#@#$#@
@#$#@#$#@
@#$#@#$#@
@#$#@#$#@
default
0.0
-0.2 0 0.0 1.0
0.0 1 1.0 0.0
0.2 0 0.0 1.0
link direction
true
0
Line -7500403 true 150 150 90 180
Line -7500403 true 150 150 210 180
@#$#@#$#@
0
@#$#@#$#@
