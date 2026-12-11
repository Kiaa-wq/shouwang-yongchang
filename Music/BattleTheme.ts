import type { MusicDefinition } from "Agent/Gen/Music";

export const definition: MusicDefinition = {
  output: "Game/assets/audio/bgm-battle.ogg",
  synth: { file: "Audio/GeneralUserGS.sf3" },
  composition: {
    style: "tense",
    seed: 11322,
    duration: 60,
    tempo: 112,
    key: "D",
    mode: "pentatonic",
    progression: ["vi", "I", "vi", "I"],
    structure: ["A", "B", "A", "C", "A", "B", "A"],
  },
  arrangement: {
    intensity: 0.76,
    barsPerSection: 4,
    melodyComplexity: 0.53,
    rhythmComplexity: 0.66,
    variation: 0.57,
    drumGain: 1.54,
  },
  instruments: {
    lead: { bank: 0, program: 48 },
    bass: { bank: 0, program: 116 },
    harmony: { bank: 0, program: 44 },
    drums: { bank: 128, program: 48 },
  },
  effects: { volume: 0.5, stereo: true, reverb: 0.09 },
};
