/// How a Usurpador wakes the Seron: their school of power.
///
/// What each one is, and who can be what: docs/CLASES_Y_PODERES.md.
enum Poder {
  /// The Seron of the stars.
  cosmico,

  /// The Fuego primero, asleep since Constelar was born.
  infernal,

  /// What's left of worlds that went out.
  necromancia,

  /// The absence that fills whoever was emptied.
  abismo,

  /// One's own, given whole.
  sangre,

  /// The golden one of the Celestiales, borrowed.
  sagrado,

  /// What touched the dark of the edge.
  sombra,

  /// Seron read as threads.
  tecnomancia,

  /// What goes back to the earth and the water.
  naturaleza,

  /// Instinct.
  bestial,

  /// Woven ash of light.
  ilusion,

  /// The deep one that shapes metal.
  forja,

  /// Words, letters, stained glass.
  memoria,

  /// The crust soaked in the king's fire.
  jade,

  /// One's own, spun down to where no light goes.
  inframundo,

  /// What lets things change.
  fin,

  /// What lives on in a thing someone loved.
  reliquia,

  /// What changes hands when a word is given.
  trueque,

  /// A black fire that burns nothing: it unmakes.
  calcinacion,
}

/// What the Seron made of their body when they transcended.
enum Linaje {
  humano,
  astral,
  cornudo,
  escamado,
  driade,
  bestial,
  forjado,
  draconido,
  cristalino,
  infernal,
  alado,
  noMuerto,
  sombrio,
  dual,
  sangriento,
  oni,

  /// Never born, never transcended: a spark that learned to be someone.
  chispa,
}

/// What a Usurpador is, besides their name: what they fight with and what
/// they became. Their class goes by name in the app's words (`claseOf`).
class Naturaleza {
  const Naturaleza(this.poderes, this.linaje);

  /// The main one first.
  final List<Poder> poderes;
  final Linaje linaje;

  /// By Usurpador's id.
  static const of = <String, Naturaleza>{
    'nekros': Naturaleza([Poder.abismo], Linaje.sombrio),
    'valthor': Naturaleza([Poder.infernal], Linaje.infernal),
    'astraeus': Naturaleza([Poder.cosmico], Linaje.astral),
    'thanatos': Naturaleza([Poder.fin, Poder.cosmico], Linaje.forjado),
    'afelio': Naturaleza([Poder.calcinacion], Linaje.chispa),
    'celes': Naturaleza([Poder.cosmico], Linaje.astral),
    'aurelia': Naturaleza([Poder.sagrado], Linaje.alado),
    'lyra': Naturaleza([Poder.cosmico, Poder.sagrado], Linaje.cornudo),
    'caelum': Naturaleza([Poder.cosmico, Poder.memoria], Linaje.astral),
    'malakor': Naturaleza([
      Poder.necromancia,
      Poder.tecnomancia,
    ], Linaje.noMuerto),
    'kargoth': Naturaleza([Poder.infernal, Poder.necromancia], Linaje.infernal),
    'ignis_vrak': Naturaleza([Poder.infernal], Linaje.draconido),
    'lilith': Naturaleza([Poder.inframundo], Linaje.humano),
    'valkan': Naturaleza([Poder.abismo, Poder.sagrado], Linaje.infernal),
    'vaelor': Naturaleza([Poder.sangre], Linaje.sangriento),
    'ignis_umbra': Naturaleza([Poder.infernal, Poder.sombra], Linaje.dual),
    'kaelen': Naturaleza([Poder.sombra, Poder.bestial], Linaje.bestial),
    'kitsune': Naturaleza([Poder.ilusion], Linaje.bestial),
    'vectron': Naturaleza([Poder.sombra], Linaje.forjado),
    'midas': Naturaleza([Poder.trueque], Linaje.humano),
    'kurogane': Naturaleza([Poder.sombra], Linaje.infernal),
    'pyros': Naturaleza([Poder.infernal, Poder.memoria], Linaje.infernal),
    'gorgoroth': Naturaleza([Poder.forja], Linaje.forjado),
    'anselmo': Naturaleza([Poder.necromancia], Linaje.forjado),
    'ironclad': Naturaleza([Poder.infernal], Linaje.infernal),
    'ragnar': Naturaleza([Poder.bestial, Poder.infernal], Linaje.bestial),
    'akane': Naturaleza([Poder.memoria], Linaje.humano),
    'ares_x': Naturaleza([
      Poder.necromancia,
      Poder.tecnomancia,
    ], Linaje.forjado),
    'jadkar': Naturaleza([Poder.jade], Linaje.oni),
    'kael': Naturaleza([Poder.tecnomancia], Linaje.humano),
    'kaida': Naturaleza([Poder.naturaleza], Linaje.driade),
    'khora': Naturaleza([Poder.reliquia], Linaje.humano),
    'nerida': Naturaleza([Poder.naturaleza], Linaje.escamado),
    'ren': Naturaleza([Poder.reliquia], Linaje.humano),
    'sora': Naturaleza([Poder.memoria], Linaje.cristalino),
    'vanguard': Naturaleza([Poder.tecnomancia], Linaje.forjado),
    'vespera': Naturaleza([Poder.sombra], Linaje.cornudo),
    'vulkan': Naturaleza([Poder.forja, Poder.bestial], Linaje.bestial),
    'amaya': Naturaleza([Poder.jade], Linaje.humano),
    'tatsu': Naturaleza([Poder.infernal], Linaje.humano),
  };
}
