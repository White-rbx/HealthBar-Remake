# Pre.45.17 — Scientific figures

The graph renderer accepts an educational energy profile recipe. It draws the pathway, dashed reference levels and arrows through the shared graph primitives. Er and Ep determine the endpoints. Peak is max(Er,Ep) plus the input barrier, and the plot reports both activation energies and signed ΔE. Catalyst reduction is bounded by the barrier above the higher endpoint. Updating a reactive input reuses the same plot.

The endothermic reference fixture gives Er 20, Ep 70, peak 120, Ea1 100, Ea2 50 and ΔE +50. The exothermic fixture gives Er 70, Ep 30, peak 150, Ea1 80, Ea2 120 and ΔE −40. Both datasets are illustrative. Tested educational graph descriptors also cover reaction rate, concentration–time, heating, titration, Maxwell–Boltzmann shape, waves and vectors using data series or a mathematical function.

Production marker extraction, strict validation and mock mounting passed. Mobile and PC UAT should compare the endothermic and exothermic diagrams, vary the product energy, and verify the catalyst changes the peak while both endpoints stay fixed.
