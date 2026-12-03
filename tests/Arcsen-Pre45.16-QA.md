# Pre.45.16 — Native 3D plots

The existing scene envelope accepts scene3d.graph with finite axis bounds, labels and units, and a scatter, curve, vector or height-field recipe. The surface is a wireframe of 3–5 sample positions per axis. Height is mathematical Z and maps to the ViewportFrame's vertical dimension. Each axis independently fits its stated range to local scene dimensions. Projected axis labels reuse scene projection. Graph parts count against the shared scene budget and are allocated only on Open.

A chart can reference a numeric state from the scene's Native panel. Each update reuses scene-owned parts, and the idle chart needs no sampling loop. Closing the scene removes the camera, parts and labels. Default plot interaction supplies camera rotation, zoom and Reset View unless the scene explicitly sets interaction.

Mocks passed graph permission and route checks, budget limits, lazy mount, spatial labels, parameter updates and cleanup. The wave surface prompt fixture passes production extraction, validation and mocked mounting. Mobile and PC UAT still need to check touch/pointer orbit, zoom, Reset View, projected axes and updating a parameter without opening a second scene. [Roblox ViewportFrame documentation](https://create.roblox.com/docs/ui/viewport-frames)
