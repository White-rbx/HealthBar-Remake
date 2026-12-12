-- Deterministic authored educational examples: not live AI output.
return {
    [==[{
  "version": 1,
  "title": "Fictional measurement lesson",
  "nodes": [
    {
      "id": "monitor",
      "kind": "medical-simulation",
      "scenario": "sample-a",
      "window": 4
    },
    {
      "id": "body",
      "kind": "anatomy",
      "topic": "heart"
    },
    {
      "id": "units",
      "kind": "knowledge-check",
      "mode": "single",
      "question": "Which unit is used for pressure in this fictional panel?",
      "options": [
        "BPM",
        "mmHg",
        "°C"
      ],
      "answer": 2,
      "hint": "Look at the pressure label.",
      "explanation": "mmHg is a pressure unit."
    }
  ]
}]==],
    [==[{
  "version": 1,
  "title": "Classroom motion lesson",
  "nodes": [
    {
      "id": "pendulum",
      "kind": "physics-simulation",
      "scenario": "pendulum",
      "parameters": {
        "length": 1,
        "angle": 10
      }
    },
    {
      "id": "motion",
      "kind": "physics-simulation",
      "scenario": "acceleration",
      "parameters": {
        "velocity": 2,
        "acceleration": 1
      }
    },
    {
      "id": "question",
      "kind": "knowledge-check",
      "mode": "numeric",
      "question": "For v₀=2 m/s and a=1 m/s², what is v after 3 s (m/s)?",
      "answer": 5,
      "tolerance": 0.01,
      "explanation": "v = v₀ + at = 2 + 1 × 3 = 5 m/s."
    }
  ]
}]==],
    [==[{
  "version": 1,
  "title": "Waves and introductory models",
  "nodes": [
    {
      "id": "wave",
      "kind": "physics-simulation",
      "scenario": "wave"
    },
    {
      "id": "optics",
      "kind": "physics-simulation",
      "scenario": "optics"
    },
    {
      "id": "circuit",
      "kind": "physics-simulation",
      "scenario": "circuit"
    },
    {
      "id": "buoyancy",
      "kind": "physics-simulation",
      "scenario": "buoyancy"
    },
    {
      "id": "check",
      "kind": "knowledge-check",
      "mode": "multiple",
      "question": "Which are units of frequency and time?",
      "options": [
        "Hz",
        "kg",
        "s"
      ],
      "answer": [
        1,
        3
      ],
      "explanation": "Frequency is measured in hertz and time in seconds."
    }
  ]
}]==],
}
