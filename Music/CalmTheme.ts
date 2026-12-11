import type { MusicDefinition } from "Agent/Gen/Music";

export const definition: MusicDefinition = {
  output: "Game/assets/audio/bgm-calm.ogg",
  synth: { file: "Audio/GeneralUserGS.sf3" },
  composition: {
    style: "calm",
    seed: 11321,
    duration: 60,
    tempo: 64,
    key: "D",
    mode: "pentatonic",
    progression: ["I", "I", "vi", "I"],
    structure: ["A", "A", "B", "A"],
  },
  arrangement: {
    intensity: 0.27,
    barsPerSection: 4,
    melodyComplexity: 0.38,
    rhythmComplexity: 0.28,
    variation: 0.34,
    drumGain: 0,
  },
  instruments: {
    lead: { bank: 0, program: 77 },
    bass: { bank: 0, program: 107 },
    harmony: { bank: 0, program: 49 },
    drums: "brush",
  },
  effects: { volume: 0.5, stereo: true, reverb: 0.16, delay: 0.04 },
};
