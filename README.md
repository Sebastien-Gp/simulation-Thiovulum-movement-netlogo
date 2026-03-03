# simulation-Thiovulum-movement-netlogo
Thiovulum Bacteria Movement Simulation with NetLogo
# Thiovulum Bacteria Movement Simulation

This NetLogo simulation models the collective behavior and chemotaxis of *Thiovulum* bacteria in a marine environment. The model explores how bacteria navigate sulfide gradients, interact with peers (flocking), and resist environmental forces like water currents.

## 🔬 Purpose 
The goal is to simulate how bacteria:
1.  **Locate** nutrient sources (sulfide) using gradient-climbing logic.
2.  **Maintain** their position within high-concentration patches.
3.  **Coordinate** movement through flocking behaviors (Alignment, Cohesion, Separation).
4.  **React** to external physical constraints like marine current flows.

---

## How to Use
### 1. Setup
* **Population**: The simulation starts with 900 bacteria divided into three speed groups: **Slow (Blue)**, **Medium (Green)**, and **Fast (Red)**.
* **Sources**: Use the `source-size` sliders to set the radius of the three sulfide zones.
* **Flocking**: Adjust the `vision` and `separation` sliders to define social interaction rules.
* **Click the `INITIALISE` button** to generate the environment and agents.

### 2. Run
* **Click the `GO` button** to start the simulation.
* Observe the logic as bacteria transition from searching (long-range movement) to wandering (erratic, localized movement) once they find sulfide.

---

## Parameter Guide

### **Environmental Parameters**
| Parameter | Description |
| :--- | :--- |
| **`source-size-1/2/3`** | Controls the radius of the chemical sources. Larger sizes create bigger "safe zones." |
| **`current-strength`** | The intensity of the water flow that passively displaces the bacteria. |

### **Behavioral (Flocking) Parameters**
| Parameter | Description |
| :--- | :--- |
| **`vision`** | The distance within which a bacterium "sees" and reacts to its neighbors. |
| **`minimum-separation`** | The desired personal space between bacteria to prevent overcrowding. |
| **`max-separate-turn`** | Agility factor: how sharply a bacterium turns to avoid a collision. |
| **`max-align-turn`** | How quickly an agent steers to match the heading of the flock. |
| **`max-cohere-turn`** | How strongly an agent steers toward the center of the group. |



---

##Key Behaviors

### **Chemotaxis (Gradient Climbing)**
Bacteria use a local sensing method. If they are in a "zero-sulfide" area, they scan for the nearest patch with a concentration > 0 and turn towards it. Once inside a source, they use a wider scan (`in-radius 9`) to find the densest part of the gradient.

### **Marine Current Displacement**
The current is a global vector $(x, y)$ that changes every 50 ticks. It represents a passive physical force: it updates the `xcor` and `ycor` of the bacteria without changing their internal `heading`, simulating a swimmer being pushed by a tide.

### **Wandering Mode**
Once a bacterium reaches a source, it enters a `wander` state. It moves forward but performs a 180-degree turn if it detects it is about to leave the sulfide zone (using a very short `in-radius 0.001` check), effectively "trapping" itself within the nutrient area.

---

## Observations & Analysis
* **Aggregation**: Watch how the three subgroups (Slow, Medium, Fast) reach the sources at different times.
* **Current Impact**: High `current-strength` can "wash away" bacteria from their targets, forcing them to constantly swim back against the flow.
* **Phase Transition**: Experiment with `vision`. At low vision, bacteria act as individuals; at high vision, they form dense, swirling collective structures.

---

## Technical Details
* **Model Version**: NetLogo 6.x
* **Created by**: Zohra MARIE
* **Supervision**: S. REGIS and O. GROS
* **Inspiration**: Bacterial chemotaxis and agent-based fluid dynamics.

---
