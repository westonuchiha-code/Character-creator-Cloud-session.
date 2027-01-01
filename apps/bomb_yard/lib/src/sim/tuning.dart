/// The numbers that say how it feels (seconds, squares a second), all in
/// one place to be changed after playing.
library;

const fuseTime = 3.0; // From lighting to the blast.
const blastTime =
    0.35; // How long the blast is dangerous: as long as it looks it.
const walkSpeed = 2.7, speedStep = 0.55, topSpeed = 5.0;
const startLives = 3, startBombs = 1, startBlast = 1;
const mostBombs = 8, mostBlast = 8;
const downTime = 2.2; // Lying there before the next try.
const safeTime = 2.5; // Nothing hurts just after coming back.
const touchDistance = 0.62; // How near an enemy has to be to hurt.
const enemySpeeds = {'slow': 0.9, 'quick': 1.6, 'hunter': 1.9};

/// How far off (in steps) a hunter smells the player.
const hunterReach = 7;
