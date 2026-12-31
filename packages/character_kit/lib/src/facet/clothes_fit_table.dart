// Written by the Character Creator's tool/garment_fit_test.dart
// (PART=table). Do not edit by hand.
//
// By garment and body (`female`, `male`, `anime`): what goes wrong
// (`<level> <code>`) in which moves, by how many millimetres, the worst
// first. A garment listed with nothing suits every move.
const clothesFitTable = <String, Map<String, Map<String, String>>>{
  'low_belt_butterfly': {'female': {}, 'male': {}},
  'low_belt_western': {'female': {}, 'male': {}},
  'low_blouse_denim_puff': {
    'female': {
      'red handInHand': 'poseArmsFoldedMirror 66, emoHollowDread 61',
      'yellow armInHead': 'ledgeDrop 32, fall 27',
      'yellow armInLeg': 'swimOut 52, boxPickUp 41, boxPutDown 41',
      'yellow handInHand':
          'emoContempt 39, emoUnimpressed 39, leanWall 39, poseArmsFolded 39',
      'yellow sleeveInHead': 'fall 30, dead 29, ropeClimb 29',
    },
    'male': {
      'yellow armInHead': 'ropeClimb 30, ledgeDrop 28',
      'yellow armInLeg': 'boxPickUp 44, boxPutDown 44, swimOut 42, pushUp 31',
      'yellow handInHand':
          'poseArmsFolded 33, poseArmsFoldedMirror 32, emoHollowDread 27, '
          'poseHemKick 26, standCrossedRock 26',
      'yellow sleeveInHead': 'ropeClimb 35, ledgeDrop 26',
    },
  },
  'low_blouse_ribbon': {
    'female': {'yellow handInHand': 'poseHemKickMirror 32'},
    'male': {'yellow handInHand': 'standCrossedRock 39, standArmsCrossed 31'},
  },
  'low_boot_cartoon': {
    'female': {},
    'male': {'yellow armInLeg': 'swimOut 31'},
  },
  'low_boot_chelsea': {'female': {}, 'male': {}},
  'low_boot_cowboy': {'female': {}, 'male': {}},
  'low_boot_denim': {'female': {}, 'male': {}},
  'low_boot_dials': {'female': {}, 'male': {}},
  'low_boot_flames': {'female': {}, 'male': {}},
  'low_boot_folded': {'female': {}, 'male': {}},
  'low_boot_furry': {
    'female': {},
    'male': {'yellow armInLeg': 'swimOut 31'},
  },
  'low_boot_moto': {'female': {}, 'male': {}},
  'low_boot_shearling': {'female': {}, 'male': {}},
  'low_boot_slouch': {'female': {}, 'male': {}},
  'low_boot_snow': {'female': {}, 'male': {}},
  'low_boot_tall': {'female': {}, 'male': {}},
  'low_cardigan_open_knit': {
    'female': {
      'yellow handInHand':
          'leanWall 37, emoHollowDread 36, poseArmsFoldedMirror 36, '
          'emoContempt 32, emoUnimpressed 32, poseArmsFolded 32',
    },
    'male': {
      'yellow armInTrunk': 'standCrossedRock 26',
      'yellow handInHand': 'standCrossedRock 33, poseHemKick 28',
      'yellow hemInLeg': 'limitOverdrive 28, ledgeClimbUp 26',
    },
  },
  'low_cardigan_ringed': {
    'female': {'yellow handInHand': 'poseHemKickMirror 28'},
    'male': {
      'yellow armInTrunk': 'swimOut 29, ledgeQuickUp 27',
      'yellow handInHand': 'poseArmsFolded 28',
      'yellow hemInLeg': 'wallClimb 37, limitOverdrive 28',
    },
  },
  'low_cardigan_sleeveless': {
    'female': {},
    'male': {
      'yellow armInLeg': 'saikeireiFolded 29',
      'yellow handInHand': 'poseArmsFoldedMirror 31',
      'yellow hemInLeg': 'ledgeClimbUp 33, kickHighRound 27',
    },
  },
  'low_crop_kitten': {'female': {}, 'male': {}},
  'low_crop_teddy': {'female': {}, 'male': {}},
  'low_crop_zip': {
    'female': {},
    'male': {
      'yellow handInHand':
          'standCrossedRock 32, poseArmsFoldedMirror 27, standArmsCrossed 26',
    },
  },
  'low_dress_denim': {
    'female': {
      'red legThroughCloth':
          'dramaCartwheel 582, fallDiveOver 568, kickHandstand 461, '
          'kickKungFu 253, kickLowFlurry 229, kickFront 197, kickSnap 172, '
          'swimOut 130, fallTripReach 123, fallDespair 122, '
          'kickHighRound 122, fallCollapse 115, riverKnees 115, '
          'underCarWork 101, walkPunch 99, swagArmsUp 98, ledgeClimbUp 97, '
          'rooftop 95, swagHighStep 90, runningMan 89, shortCrossKick 89, '
          'kickSideDouble 84, kickJump 83, boxKnees 82, ladderClimbTop 76, '
          'stoolSit 75, shortKickSpin 69, poseLookout 68, fieldKnees 65, '
          'stackGetUp 64, runCrash 63, dramaSplits 61, kickSpinHigh 61, '
          'kneelChildTalk 59, poseLookoutMirror 59, fallBellySlide 58, '
          'kickPunt 58, kneelChildUp 58, kneelToChild 58, energyBlast 57, '
          'energyHand 56, fallThrownBack 55, kick 54, sadKneel 54, '
          'shortKissKick 54, cheerPrance 53, houseParty 52, '
          'poseSitBackMirror 52, fallBackSplash 51, fallFaceFirst 51',
      'yellow clothOffFloor':
          'emoGrief 251, partyCrawl 243, dramaHairToss 241, dogeza 237, '
          'seizaBow 236, emoLoneliness 212, fallSlipGetUp 211, crawl 208, '
          'kneel 208, fallKneesHands 172, landHard 161, fallCollapse 159, '
          'sadKneel 146, fallBuckle 140, fallFaceFirst 117, dramaScream 98, '
          'fallDespair 80',
      'yellow legThroughCloth':
          'dead 50, stoolOff 49, oldSchoolShake 48, tomAndJerry 47, run 46, '
          'wallClimb 46, energyChest 45, fleeRun 45, boxHook 44, '
          'longJump 44, breakRock 43, fallSlipFeetUp 43, poseHemKick 43, '
          'repairCrouch 43, shortHipHitch 43, fallBuckle 42, '
          'rideOllie_s60 42, alleyCombo 41, energyFire 41, rideOllie_s80 41, '
          'stackKnockedOver 41, kneel 40, mixGroove 40, riverTwist 39, '
          'energyHold 38, minePlace 38, energyRecoil 37, fallKneesHands 37, '
          'fallWornOut 37, stomp 37, clubLow 36, clubWave 35, ridePush 35, '
          'ridePush_s30 35, ridePush_s34 35, ridePush_s40 35, '
          'ridePush_s60 35, ridePush_s80 35, shortHipSway 35, runTurn 34, '
          'energyCharge 33, getUp 32, lie 32, shortLeanStep 32, '
          'stackNearMiss 32, dramaScream 31, pushUp 31, shortKneeTurn 31, '
          'ledgeQuickUp 30, kickSpinBack 29, poseHemKickMirror 29, '
          'victoryDance 29, victoryDanceSword 29, bowDeep 28, chainRiver 28, '
          'dance 28, ko 28, landHard 28, rideCruise_b51 28, dodgeStep 27, '
          'fallCurlUp 27, fila 27, rideCruise_s60 27, rideCruise_s80 27, '
          'rideOllie_s40 27, crouchWalk 26, hitHeavy 26, roboCop 26, '
          'walkLoose 26, ladderClimb 25, rogerRabbit 25, attack 24, '
          'boxJab 24, cheerHeelJump 24, emoGrief 24, idleTwoStep 24, '
          'ledgeJumpUp 24, ledgeJumpUpRun 24, limitOverdrive 24, '
          'limitSteelRush 24, limitWildWings 24, rideCruise_b47 24, '
          'rideOllie 24, riverSpell 24, twoStep 24, doorPull 23, '
          'jumpBigForward 23, rideCruise_b42 23, rideOllie_b51 23, '
          'rideOllie_s34 23, clubPoint 22, dramaHairToss 22, emoTease 22, '
          'fieldStomp 22, ledgeQuickUpRun 22, mixSky 22, openChest 22, '
          'partyStomp 22, rideCruise_s40 22, walkCool 22, walkFling 22, '
          'cheerFlip 21, guard 21, partyMachine 21, rideCruise 21, '
          'rideCruise_b36 21, rideOllie_b47 21, alleyBounce 20, boxCover 20, '
          'boxDuck 20, defendMagic 20, gearStance 20, mixReach 20, '
          'revive 20, rideCruise_s34 20, rideOllie_b42 20, seizaBow 20, '
          'walkBouncy 20, boxPickUp 19, boxPutDown 19, rideCruise_s30 19, '
          'ridePush_b36 19, ridePush_b42 19, ridePush_b47 19, '
          'ridePush_b51 19, bedGetUp 18, crouch 18, riverSweep 18, '
          'throwItem 18, alleyStrut 17, rideOllie_b36 17, bedGetIn 16, '
          'chainAlley 16, energyFinger 16, limitStarfall 16, stepForward 16, '
          'walkStomp 16, bartSimpson 15, dogeza 15, land 15, '
          'shortWideRock 15, sweep 15, energyMouth 14, nodRoll 14, '
          'partySharp 14, poseHipsBack 14, poseWallLean 14, smurf 14, '
          'swimUnder 14, chainClub 13, doorOpen 13, emoAdoration 13, '
          'emoLoneliness 13, fallSlipGetUp 13, flyGirls 13, koLying 13, '
          'lookDownEdge 13, stepBack 13, wallKickLeft 13, castMagic 12, '
          'fieldWings 12, posePowerMirror 12, runStop 12, stackStand 12, '
          'bartTwo 11, baseballBat 11, cheerBigLeap 11, emoSpirited 11, '
          'fall 11, gogoStep 11, mixWings 11, push 11, rideOllie_s30 11, '
          'shortElbowFrame 11, special 11, wallKickRight 11',
    },
    'male': {
      'red legThroughCloth':
          'dramaCartwheel 589, fallDiveOver 581, bedSleep 516, '
          'kickHandstand 456, bedGetUp 393, bedGetIn 384, kickFront 252, '
          'kickKungFu 249, kickLowFlurry 243, kickSnap 225, '
          'underCarWork 198, swimOut 144, fallDespair 126, '
          'fallTripReach 119, fallCollapse 112, kickSpinHigh 108, '
          'kickHighRound 97, swagArmsUp 91, riverKnees 89, boxKnees 86, '
          'kickPunt 86, walkPunch 86, swagHighStep 83, kickSideDouble 81, '
          'ledgeClimbUp 76, partyCrawl 74, poseLookoutMirror 74, '
          'shortDropBounce 72, stackGetUp 72, ladderClimbTop 71, '
          'kickJump 70, runCrash 69, energyRecoil 68, runningMan 66, '
          'shortSpinDrop 65, stoolSit 65, fallBellySlide 64, '
          'shortCrossKick 63, poseLookout 62, wallClimb 60, fieldStomp 58, '
          'mixSky 58, partyMachine 58, repairCrouch 58, breakRock 56, '
          'fallThrownBack 56, kick 56, sadKneel 56, kneelToChild 55, '
          'dramaSplits 54, fallSlipFeetUp 54, kneelChildTalk 54, '
          'kneelChildUp 54, rooftop 54, fleeRun 53, getUp 53',
      'yellow clothOffFloor':
          'emoGrief 299, dramaHairToss 261, dogeza 210, emoLoneliness 207, '
          'seizaBow 205, kneel 201, partyCrawl 181, sadKneel 168, '
          'fallBuckle 151, fallCollapse 151, crawl 131, fallSlipGetUp 126, '
          'fallFaceFirst 124, landHard 104, fallKneesHands 87, fallDespair 82',
      'yellow legThroughCloth':
          'lie 52, runTurn 52, stoolOff 52, cheerPrance 51, '
          'fallFaceFirst 51, dead 50, longJump 50, oldSchoolShake 50, '
          'dramaScream 49, energyChest 49, energyHand 49, energyHold 49, '
          'riverTwist 49, rogerRabbit 49, shortHipHitch 49, '
          'fallKneesHands 48, fieldKnees 47, jumpBigForward 47, '
          'kickSpinBack 47, shortKickSpin 47, dogeza 46, fallBuckle 46, '
          'clubWave 45, energyBlast 43, landHard 43, ledgeJumpUp 40, '
          'ledgeJumpUpRun 40, ledgeQuickUpRun 40, ko 39, minePlace 39, '
          'clubPoint 38, fallSlipGetUp 38, houseParty 38, limitOverdrive 38, '
          'limitWildWings 38, fallWornOut 37, kneel 37, seizaBow 37, '
          'fallBackSplash 36, fila 36, mixGroove 36, shortHipSway 36, '
          'dramaHairToss 35, emoSulk 34, energyFire 34, offBalance 34, '
          'crouchWalk 33, ladderClimb 33, pushUp 32, rideOllie_s60 32, '
          'rideCruise_s60 31, rideCruise_s80 31, ridePush_b36 31, '
          'ridePush_b42 31, ridePush_b47 31, ridePush_b51 31, '
          'shortKissKick 31, poseSitBackMirror 30, rideCruise_b51 30, '
          'rideOllie_s80 30, stackKnockedOver 30, tomAndJerry 30, dance 28, '
          'riverSpell 28, victoryDance 28, victoryDanceSword 28, '
          'energyCharge 26, rideCruise_b47 26, boxJab 25, roboCop 25, '
          'alleyStrut 24, emoTease 24, poseSitBack 24, rideOllie_b51 24, '
          'wallKickLeft 24, boxCover 23, boxDuck 23, fall 23, '
          'posePowerMirror 23, riverSweep 23, alleyCombo 21, boxHook 21, '
          'dodgeStep 21, doorPull 21, rideCruise_b42 21, stomp 21, '
          'swagHopOut 21, wallKickRight 21, attack 20, boxPickUp 20, '
          'boxPutDown 20, groundPoundLand 20, nodSway 20, rideOllie_b47 20, '
          'sweep 20, twoStep 20, walkStomp 20, cheerBigLeap 19, '
          'energyFinger 19, energyMouth 19, idleTwoStep 19, ledgeQuickUp 19, '
          'partySharp 19, posePower 19, rideCruise_s40 19, riverSway 19, '
          'shortKneeTurn 19, shortWideRock 19, stepBack 19, alleyBounce 18, '
          'chainClub 18, emoAdoration 18, hatchOut 18, mixReach 18, '
          'shortLeanStep 18, skyDive 18, bow 17, chainAlley 17, '
          'defendMagic 17, hatchIn 17, partyWide 17, poseWallLean 17, '
          'rideCruise 17, rideCruise_b36 17, walkCool 17, hitHeavy 16, '
          'limitSteelRush 16, lookDownEdge 16, partyStomp 16, '
          'rideCruise_s34 16, rideOllie_b42 16, ridePush 16, '
          'ridePush_s30 16, ridePush_s34 16, ridePush_s40 16, '
          'ridePush_s60 16, ridePush_s80 16, walkLoose 16, cheerFlip 15, '
          'dramaHairBounce 15, flyGirls 15, pickUp 15, rideOllie_s40 15, '
          'shrineBow 15, throwItem 15, clubLow 14, guard 14, nodRoll 14, '
          'shortElbowFrame 14, smurf 14, sofaSlump 14, stackNearMiss 14, '
          'stackStand 14, bartTwo 13, butterflyB 13, cheerWideJump 13, '
          'emoHaggard 13, limitStarfall 13, rideCruise_s30 13, rideOllie 13, '
          'rideOllie_b36 13, rideStand_s60 13, rideStand_s80 13, '
          'riverTurn 13, bowDeep 12, boxWalk 12, dodgeSlide 12, '
          'fieldWings 12, knockedBack 12, nodPoint 12, openChest 12, '
          'poseHipsBack 12, pull 12, rideOllie_s34 12, rideStand_b51 12, '
          'runStop 12, stepForward 12, doorOpen 11, emoSpirited 11, '
          'fieldSway 11, poseWallLeanMirror 11, shortLeanBack 11, '
          'sofaFlop 11, walkBouncy 11',
    },
  },
  'low_dress_dots': {
    'female': {
      'red legThroughCloth':
          'breakPop 297, shortKickSpin 266, shortSpinDrop 250, '
          'kickHandstand 160, kickSpinBack 111, bedGetIn 97, kickFront 97, '
          'bedGetUp 95, fallCurlUp 93, groundPoundStart 93, '
          'poseSitBackMirror 92, fallThrownBack 89, standUp 89, '
          'jumpBigForward 88, getUp 85, poseSitBack 85, fallSlipFeetUp 84, '
          'sit 82, stackGetUp 82, kickHighRound 81, longJump 81, '
          'offBalance 81, kickKungFu 80, doubleJump 78, dramaSplits 78, '
          'runCrash 78, wallClimb 78, ladderClimb 76, hatchOut 75, '
          'partyCrawl 75, seizaBow 75, kickSnap 74, lie 74, '
          'fallSlipGetUp 73, wallKickLeft 71, fallWornOut 70, hatchIn 70, '
          'kickSpinHigh 70, pushUp 70, boxPutDown 68, swimOut 68, '
          'boxPickUp 67, fall 66, landHard 66, stoolOff 66, '
          'groundPoundLand 65, crawl 63, minePlace 62, repairCrouch 61, '
          'secondHop 58, stoolDrink 58, wallKickRight 55, ladderClimbTop 53, '
          'dogeza 51, kickJump 51',
      'yellow clothOffFloor':
          'landHard 172, emoGrief 99, seizaBow 96, fallSlipGetUp 94, '
          'fallCollapse 82, kneel 80, dogeza 77, emoLoneliness 74, '
          'sadKneel 64, fallFaceFirst 63',
      'yellow legThroughCloth':
          'stoolIdle 50, benchSit 49, benchUp 49, stoolSit 46, dead 41, '
          'fallTripReach 41, ledgeClimbUp 41, fallBellySlide 40, '
          'fallKneesHands 39, fieldKnees 39, fallFaceFirst 31, kneel 30, '
          'kickLowFlurry 29, shortDropBounce 29, boxKnees 28, '
          'fallCollapse 28, fallDespair 27, emoLoneliness 26, ko 23, '
          'sadKneel 21, kneelChildTalk 19, kneelChildUp 18, kneelToChild 18, '
          'emoGrief 16, kickSideDouble 16, dramaHairToss 14, runningMan 14, '
          'dramaScream 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 160, dramaSplits 96, ladderClimb 96, crawl 94, '
          'kickFront 94, offBalance 93, fallSlipGetUp 92, hatchIn 91, '
          'hatchOut 91, stoolOff 91, ladderClimbTop 90, runCrash 89, lie 86, '
          'poseSitBackMirror 86, shortKickSpin 86, groundPoundStart 84, '
          'wallKickRight 84, fallCurlUp 82, fallThrownBack 82, '
          'stackGetUp 82, shortDropBounce 81, shortSpinDrop 81, '
          'groundPoundLand 79, pushUp 79, sit 79, boxPickUp 78, seizaBow 78, '
          'boxPutDown 77, standUp 77, wallKickLeft 77, fallSlipFeetUp 76, '
          'kickKungFu 76, poseSitBack 76, doubleJump 75, fallWornOut 75, '
          'getUp 75, bedGetIn 74, longJump 74, dogeza 73, bedGetUp 72, '
          'partyCrawl 72, secondHop 71, kickHighRound 70, ledgeClimbUp 70, '
          'kickSnap 68, kickSpinBack 68, repairCrouch 68, swimOut 66, '
          'benchSit 64, benchUp 64, jumpBigForward 61, kickSpinHigh 56',
      'yellow clothOffFloor':
          'landHard 139, fallFaceFirst 83, seizaBow 80, emoGrief 75, '
          'fallCollapse 73, dogeza 60',
      'yellow legThroughCloth':
          'fall 52, minePlace 47, fieldKnees 45, kickJump 45, emoSulk 44, '
          'stoolSit 43, stoolIdle 36, fallBellySlide 35, boxKnees 33, '
          'fallCollapse 32, kneel 32, kneelChildTalk 32, fallFaceFirst 30, '
          'sadKneel 30, stoolDrink 29, stackKnockedOver 26, wallClimb 26, '
          'fallKneesHands 25, kickSideDouble 25, fallTripReach 24, '
          'fallDespair 23, landHard 19, kickLowFlurry 18, runningMan 16, '
          'kneelChildUp 14, kneelToChild 14, emoGrief 13, dramaHairToss 11',
    },
  },
  'low_dress_draped': {
    'female': {
      'red legThroughCloth':
          'dramaCartwheel 344, fallDiveOver 330, shortKickSpin 280, '
          'kickHandstand 273, kickFront 266, kickSpinHigh 231, '
          'shortSpinDrop 102, fallSlipFeetUp 93, groundPoundStart 92, '
          'lie 92, longJump 92, offBalance 92, wallKickRight 92, '
          'fallThrownBack 90, poseSitBackMirror 90, hatchIn 89, '
          'kickKungFu 88, poseSitBack 87, boxPickUp 86, boxPutDown 86, '
          'runCrash 86, fallCurlUp 85, getUp 85, groundPoundLand 85, '
          'stackGetUp 85, doubleJump 84, jumpBigForward 81, dramaSplits 80, '
          'wallKickLeft 80, kickSnap 79, pushUp 79, hatchOut 78, '
          'bedGetIn 77, bedGetUp 76, sit 72, fallWornOut 69, dogeza 60, '
          'kickSpinBack 60, partyCrawl 56, ledgeClimbUp 54, '
          'ladderClimbTop 53, wallClimb 53',
      'yellow clothOffFloor':
          'landHard 244, emoGrief 147, seizaBow 136, dogeza 120, '
          'fallSlipGetUp 116, crawl 103, kneel 98, fallCollapse 94, '
          'emoLoneliness 90, fallFaceFirst 76, sadKneel 75, partyCrawl 66',
      'yellow legThroughCloth':
          'repairCrouch 44, fieldKnees 38, kneelChildUp 32, kneelToChild 32, '
          'seizaBow 32, kneel 31, ladderClimb 31, landHard 31, '
          'kneelChildTalk 30, minePlace 30, swimOut 29, fallSlipGetUp 28, '
          'sadKneel 28, fallBellySlide 27, dramaHairToss 25, emoGrief 25, '
          'fallFaceFirst 23, kickHighRound 22, dead 21, fallTripReach 19, '
          'standUp 19, crawl 17, fall 17, kickLowFlurry 17, fallCollapse 16, '
          'cheerFlip 12, ko 11, runningMan 11',
    },
    'male': {
      'red legThroughCloth':
          'dramaCartwheel 350, fallDiveOver 339, shortKickSpin 296, '
          'kickHandstand 287, shortSpinDrop 283, kickSpinHigh 240, '
          'skyDive 151, fallCurlUp 95, partyCrawl 94, poseSitBackMirror 94, '
          'bedGetUp 92, groundPoundStart 92, hatchIn 92, kickSpinBack 92, '
          'poseSitBack 92, runCrash 91, hatchOut 90, dramaSplits 89, '
          'repairCrouch 89, bedGetIn 86, wallClimb 85, stackGetUp 80, '
          'doubleJump 79, longJump 78, fallThrownBack 76, wallKickRight 75, '
          'kickKungFu 74, wallKickLeft 73, ladderClimbTop 71, kickFront 69, '
          'kickSnap 69',
      'yellow clothOffFloor':
          'seizaBow 140, emoGrief 128, crawl 116, dogeza 108, landHard 106, '
          'fallSlipGetUp 97, fallCollapse 93, emoLoneliness 88, '
          'fallKneesHands 83, kneel 79, partyCrawl 71, fallFaceFirst 66, '
          'sadKneel 64',
      'yellow legThroughCloth':
          'dramaHairToss 51, seizaBow 46, emoGrief 45, dogeza 42, '
          'cheerFlip 37, landHard 37, pushUp 37, fallTripReach 35, kneel 35, '
          'fieldKnees 32, sadKneel 30, boxPutDown 29, kneelChildUp 29, '
          'kneelToChild 29, boxPickUp 28, fall 28, fallBellySlide 28, '
          'kneelChildTalk 28, minePlace 28, jumpBigForward 27, '
          'fallFaceFirst 26, fallCollapse 24, offBalance 23, fallWornOut 22, '
          'fallSlipGetUp 20, fallSlipFeetUp 19, kickJump 18, lie 18, '
          'swimOut 18, groundPoundLand 17, ladderClimb 17, crawl 14, '
          'getUp 13, sit 13, kickLowFlurry 11',
    },
  },
  'low_dress_pinafore': {
    'female': {
      'red legThroughCloth':
          'fallDiveOver 355, breakPop 341, kickHandstand 319, '
          'limitWildWings 310, shortKickSpin 289, kickSpinBack 288, '
          'shortSpinDrop 269, shortKneeTurn 255, kickSpinHigh 237, '
          'runTurn 227, wallKickLeft 186, wallKickRight 185, kickFront 175, '
          'skyDive 171, dramaSplits 161, dramaCartwheel 128, '
          'ladderClimbTop 96, doubleJump 93, groundPoundLand 93, dogeza 92, '
          'fallThrownBack 92, offBalance 92, poseSitBackMirror 91, '
          'fallCurlUp 89, groundPoundStart 88, poseSitBack 87, sit 87, '
          'fallWornOut 85, boxPutDown 84, ladderClimb 84, runCrash 84, '
          'kickKungFu 83, repairCrouch 82, secondHop 82, seizaBow 82, '
          'stoolOff 82, crawl 80, fall 80, hatchIn 80, hatchOut 80, '
          'standUp 80, fallSlipFeetUp 79, wallClimb 79, bedGetIn 78, '
          'bedGetUp 78, swimOut 78, boxDuck 74, kickSnap 74, minePlace 74, '
          'lie 71, stackGetUp 70, jumpBigForward 69, boxPickUp 68, '
          'pushUp 68, getUp 64, shortDropBounce 61, stoolSit 60, '
          'benchSit 59, benchUp 59, stoolIdle 58, landHard 55, '
          'fallSlipGetUp 54, stoolDrink 51',
      'yellow clothOffFloor':
          'landHard 163, crawl 155, fallKneesHands 102, fallSlipGetUp 97, '
          'emoGrief 86, seizaBow 78, fallBuckle 73, fallCollapse 67, '
          'dogeza 62, kneel 60',
      'yellow legThroughCloth':
          'longJump 50, fallKneesHands 47, ledgeClimbUp 41, '
          'stackKnockedOver 34, kneel 32, benchListen 30, jumpBig 29, '
          'fieldKnees 28, revive 28, benchLaugh 26, emoGrief 26, '
          'sofaFlop 26, partyCrawl 25, emoSulk 24, kickHighRound 23, '
          'dramaHairToss 22, kneelChildTalk 21, fallBuckle 19, '
          'groundPoundFall 19, tableListen 19, fallTripReach 18, '
          'emoLoneliness 13, kickPunt 12, sadKneel 12',
    },
    'male': {
      'red legThroughCloth':
          'breakPop 352, shortKickSpin 304, shortSpinDrop 288, '
          'limitWildWings 274, shortKneeTurn 273, kickSpinBack 272, '
          'bedSleep 266, bedGetIn 262, bedGetUp 262, kickHandstand 252, '
          'kickSpinHigh 241, underCarWork 226, kickFront 178, '
          'dramaSplits 170, wallKickRight 142, dramaCartwheel 130, '
          'ladderClimbTop 106, partyCrawl 98, wallClimb 97, stoolIdle 96, '
          'getUp 95, offBalance 95, runCrash 94, fall 90, pushUp 90, '
          'stoolOff 90, crawl 88, sit 88, groundPoundStart 87, '
          'ladderClimb 87, poseSitBack 87, fallBuckle 86, '
          'poseSitBackMirror 84, stoolDrink 84, hatchOut 83, hatchIn 82, '
          'wallKickLeft 81, doubleJump 80, groundPoundLand 80, '
          'fallCurlUp 79, fallThrownBack 79, landHard 79, '
          'stackKnockedOver 76, stoolSit 76, fallSlipFeetUp 75, '
          'kickKungFu 74, lie 74, fallSlipGetUp 71, sofaFlop 70, '
          'seizaBow 69, fallWornOut 68, secondHop 68, standUp 68, '
          'shortDropBounce 66, kickJump 65, dogeza 64, boxPickUp 63, '
          'boxPutDown 63, kickSnap 62, longJump 62, revive 62, jumpBig 61, '
          'ledgeClimbUp 57, stackGetUp 55, benchSit 53, benchUp 53',
      'yellow clothOffFloor': 'landHard 151',
      'yellow legThroughCloth':
          'minePlace 47, repairCrouch 44, shrineBow 44, fallKneesHands 43, '
          'kneelToChild 36, kneelChildUp 35, kneel 34, kneelChildTalk 34, '
          'kickLowFlurry 28, fieldKnees 26, emoSulk 23, swimOut 22, '
          'sadKneel 19, crouchWalk 18, pickUp 14, poseLeanThigh 14, '
          'poseLeanThighMirror 14, emoRage 13, limitOverdrive 13',
    },
  },
  'low_flannel_long': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk': 'swimOut 37, ledgeQuickUp 32, ledgeQuickUpRun 26',
      'yellow hemInLeg': 'wallClimb 26',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 50, ledgeQuickUp 49, ledgeJumpUp 41, robot 33, lie 32',
      'yellow hemInLeg': 'wallClimb 46, kickHighRound 28',
    },
  },
  'low_fleece_blanket': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 28, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 41, ledgeQuickUp 36, ledgeJumpUp 28, lookDownEdge 26',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 54, ledgeQuickUp 53, ledgeJumpUp 44, robot 38, lie 36',
      'yellow hemInLeg':
          'wallClimb 47, dramaCartwheel 44, kneelChildTalk 41, '
          'kickHighRound 40, repairCrouch 33, kickSideDouble 29, '
          'limitOverdrive 28, shortDropBounce 28, ledgeClimbUp 26',
    },
  },
  'low_glasses_cat': {
    'female': {},
    'male': {'yellow armInWorn': 'dramaNails 29, emoEmbarrassment 26'},
  },
  'low_glasses_leopard': {
    'female': {'yellow armInWorn': 'dramaNails 29'},
    'male': {
      'yellow armInWorn':
          'dramaNails 31, emoEmbarrassment 30, emoAdoration 28, emoShock 28',
    },
  },
  'low_glasses_round_thick': {
    'female': {'yellow armInWorn': 'dramaNails 29'},
    'male': {'yellow armInWorn': 'dramaNails 27'},
  },
  'low_glasses_spiral': {
    'female': {'yellow armInWorn': 'dramaNails 34'},
    'male': {'yellow armInWorn': 'dramaNails 29'},
  },
  'low_glasses_square_huge': {
    'female': {'yellow armInWorn': 'dramaNails 34'},
    'male': {
      'yellow armInWorn':
          'dramaNails 33, emoEmbarrassment 32, emoAdoration 30, emoShock 30',
    },
  },
  'low_halter_butterfly': {'female': {}, 'male': {}},
  'low_hat_beret': {
    'female': {
      'yellow armInWorn':
          'standScratchHead 59, emoConfusion 56, emoNervousLaugh 56, '
          'emoBoredom 52, emoFlirtyWink 52, emoTerror 52, '
          'poseHandsBehindHead 52, dramaHideFace 35, emoCrying 35, '
          'emoGrief 35, emoJoyTears 35, emoShame 35, emoSleepiness 35, '
          'emoTease 35, wipeBrow 35, emoPanic 33, poseHandInHairMirror 28, '
          'poseArmOnHeadMirror 26',
    },
    'male': {
      'red armInWorn': 'standScratchHead 67',
      'yellow armInWorn':
          'emoConfusion 60, emoNervousLaugh 60, emoBoredom 59, '
          'emoFlirtyWink 59, emoTerror 59, poseArmOnHeadMirror 59, '
          'poseHandsBehindHead 59, poseArmOnHead 52, sleep 45, emoPanic 44, '
          'poseHandInHair 39, dogeza 35, emoTease 35, '
          'poseHandInHairMirror 35, wipeBrow 35, emoCrying 34, '
          'emoJoyTears 29, emoSleepiness 29',
      'yellow hairInBody': 'poseArmOnHeadMirror 41, poseArmOnHead 40',
      'yellow wornUnderFloor':
          'fallWornOut 35, fallBackSplash 33, fallThrownBack 30, '
          'stackKnockedOver 30',
    },
  },
  'low_hat_boonie': {
    'female': {
      'red armInWorn': 'standScratchHead 75',
      'yellow armInWorn':
          'emoBoredom 39, emoCrying 39, emoFlirtyWink 39, emoJoyTears 39, '
          'emoNervousLaugh 39, emoSleepiness 39, emoTerror 39, '
          'poseHandsBehindHead 39, emoConfusion 38, emoTease 38, '
          'dramaHideFace 36, emoAdoration 36, emoEmbarrassment 36, '
          'emoGrief 36, emoShame 36, emoShock 36, wipeBrow 36, '
          'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow hairInBody': 'headbang 46, sadKneel 33',
    },
    'male': {
      'red armInWorn': 'standScratchHead 86',
      'red hairInBody': 'headbang 64',
      'yellow armInWorn':
          'emoNervousLaugh 55, emoConfusion 52, emoBoredom 50, '
          'emoFlirtyWink 50, emoTerror 50, poseHandsBehindHead 50, '
          'poseArmOnHead 48, poseArmOnHeadMirror 48, dogeza 47, sleep 47, '
          'emoPanic 42, poseHandInHair 42, poseHandInHairMirror 40, '
          'wipeBrow 38, dramaHairBounce 37, emoAdoration 37, '
          'emoEmbarrassment 37, emoGuilt 37, emoShock 37, emoSleepiness 37, '
          'emoTease 37, emoCrying 34, emoJoyTears 33, emoDizzy 30, '
          'emoFrustration 30, dramaHideFace 29, emoGrief 28, emoShame 28',
      'yellow hairInBody':
          'sadKneel 59, hurt 46, sad 43, poseArmOnHead 39, '
          'poseArmOnHeadMirror 39, emoLoneliness 37, lookDownEdge 37, '
          'poseHemKickMirror 34, fallCurlUp 33, fallDiveOver 33, getUp 33, '
          'lie 33, bedGetIn 30, emoDrained 29, partyCrawl 29, '
          'poseSitBack 28, poseSitBackMirror 27',
      'yellow wornUnderFloor':
          'fallBackSplash 57, fallThrownBack 56, fallWornOut 56, koLying 56, '
          'getUp 55, stackKnockedOver 55, lie 51, fallFaceFirst 47, '
          'fallBellySlide 46, fallDespair 46, fallCollapse 45, ko 39',
    },
  },
  'low_hat_cable': {
    'female': {
      'red armInWorn': 'standScratchHead 83',
      'yellow armInWorn':
          'emoConfusion 55, emoNervousLaugh 54, emoBoredom 53, '
          'emoFlirtyWink 53, emoTerror 53, poseHandsBehindHead 53, '
          'poseArmOnHead 37, poseArmOnHeadMirror 37, dramaHideFace 33, '
          'emoCrying 33, emoGrief 33, emoJoyTears 33, emoShame 33, '
          'emoSleepiness 33, emoTease 33, wipeBrow 33, emoPanic 30',
      'yellow underFloor': 'fallDiveOver 26',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 90, emoConfusion 70, emoBoredom 68, '
          'emoFlirtyWink 68, emoNervousLaugh 68, emoTerror 68, '
          'poseHandsBehindHead 68, poseArmOnHead 64, poseArmOnHeadMirror 62',
      'yellow armInWorn':
          'sleep 44, emoPanic 36, poseHandInHair 36, '
          'poseHandInHairMirror 36, dogeza 30, emoSleepiness 29, '
          'emoTease 27, emoCrying 26, emoJoyTears 26',
      'yellow hairInBody': 'poseArmOnHead 43, poseArmOnHeadMirror 36',
    },
  },
  'low_hat_cloche': {
    'female': {
      'red armInWorn': 'standScratchHead 76',
      'yellow armInWorn':
          'emoBoredom 37, emoFlirtyWink 37, emoTerror 37, '
          'poseHandsBehindHead 37, emoNervousLaugh 36, emoTease 35, '
          'emoConfusion 34, dramaHideFace 28, emoCrying 28, emoGrief 28, '
          'emoJoyTears 28, emoShame 28, emoSleepiness 28, wipeBrow 27, '
          'dramaNails 26',
      'yellow underFloor': 'fallDiveOver 35, fallThrownBack 27, getUp 27',
    },
    'male': {
      'red armInWorn': 'standScratchHead 84',
      'yellow armInWorn':
          'poseArmOnHead 48, poseArmOnHeadMirror 48, emoConfusion 47, '
          'emoNervousLaugh 43, emoBoredom 41, emoFlirtyWink 41, '
          'emoTerror 41, poseHandsBehindHead 41, dramaNails 39, sleep 39, '
          'emoPanic 36, poseHandInHair 35, poseHandInHairMirror 27',
      'yellow hairInBody': 'poseArmOnHead 34, poseArmOnHeadMirror 34',
    },
  },
  'low_hat_fedora': {
    'female': {
      'yellow armInWorn':
          'standScratchHead 40, emoPanic 37, emoCrying 32, emoSleepiness 32, '
          'poseArmOnHead 32, poseArmOnHeadMirror 32, emoJoyTears 31, '
          'emoTease 31, dramaHideFace 27, emoGrief 27, emoShame 27, '
          'emoBoredom 26, emoFlirtyWink 26, emoNervousLaugh 26, '
          'emoTerror 26, poseHandsBehindHead 26',
    },
    'male': {
      'red armInWorn': 'poseArmOnHead 61, poseArmOnHeadMirror 61',
      'yellow armInWorn':
          'emoNervousLaugh 56, emoBoredom 55, emoFlirtyWink 55, '
          'emoTerror 55, poseHandsBehindHead 55, emoConfusion 54, '
          'poseHandInHair 54, poseHandInHairMirror 47, emoPanic 45, '
          'standScratchHead 42, sleep 37, dramaHideFace 28, emoGrief 28, '
          'emoShame 28, emoSleepiness 28, emoTease 28, emoCrying 27, '
          'emoJoyTears 27',
      'yellow hairInBody': 'poseArmOnHead 33, poseArmOnHeadMirror 33',
      'yellow wornUnderFloor':
          'fallWornOut 53, fallBackSplash 51, fallThrownBack 50, '
          'stackKnockedOver 49, fallFaceFirst 46, getUp 46, fallDespair 45, '
          'koLying 45, fallBellySlide 44, fallCollapse 44, lie 40',
    },
  },
  'low_hat_fish': {
    'female': {
      'red armInWorn':
          'dramaHideFace 94, emoCrying 94, emoDizzy 94, emoFrustration 94, '
          'emoGrief 94, emoJoyTears 94, emoNervousLaugh 94, emoShame 94, '
          'emoSleepiness 94, poseWallLean 93, poseWallLeanMirror 93, '
          'wipeBrow 93, emoConfusion 92, poseLookout 91, '
          'poseLookoutMirror 91, lookout 86, emoTease 82, standScratchHead 82',
      'red wornUnderFloor': 'fallFaceFirst 63',
      'yellow armInWorn':
          'swagShades 46, emoBoredom 44, emoFlirtyWink 44, emoTerror 44, '
          'poseHandsBehindHead 44, dogeza 42, poseArmOnHead 37, '
          'poseArmOnHeadMirror 37, emoAdoration 35, emoEmbarrassment 35, '
          'emoShock 35, cough 30',
      'yellow wornUnderFloor':
          'dogeza 43, fallBellySlide 41, fallDespair 34, fallCollapse 31',
    },
    'male': {
      'red armInWorn':
          'emoTease 127, emoCrying 125, emoJoyTears 125, emoSleepiness 125, '
          'dramaHideFace 122, emoGrief 121, emoShame 121, poseLookout 118, '
          'poseLookoutMirror 118, lookout 103, wipeBrow 103, dogeza 102, '
          'emoBoredom 102, emoConfusion 102, emoNervousLaugh 102, '
          'emoTerror 102, poseHandsBehindHead 102, emoDizzy 101, '
          'emoFlirtyWink 101, emoFrustration 101, poseArmOnHead 101, '
          'poseArmOnHeadMirror 101, standScratchHead 101, poseHandInHair 88, '
          'poseWallLean 86, poseHandInHairMirror 81, poseWallLeanMirror 80',
      'red wornUnderFloor':
          'fallWornOut 114, fallBackSplash 104, stackKnockedOver 104, '
          'fallThrownBack 103, getUp 93, fallFaceFirst 92, lie 83, '
          'koLying 81, fallBellySlide 78, fallDespair 76, fallCollapse 72',
      'yellow armInWorn':
          'dramaNails 54, emoEmbarrassment 49, emoAdoration 47, emoShock 47, '
          'emoPanic 39, sleep 38',
      'yellow hairInBody': 'poseArmOnHead 33, poseArmOnHeadMirror 33',
      'yellow wornUnderFloor': 'ko 54, dogeza 44, revive 38, fallDiveOver 28',
    },
  },
  'low_hat_flat_cap': {
    'female': {
      'red armInWorn': 'standScratchHead 64',
      'yellow armInWorn':
          'wipeBrow 50, emoSleepiness 36, emoTease 35, emoCrying 34, '
          'emoEmbarrassment 34, emoBoredom 33, emoConfusion 33, '
          'emoFlirtyWink 33, emoNervousLaugh 33, emoTerror 33, '
          'poseHandsBehindHead 33, dramaHideFace 31, emoGrief 31, '
          'emoJoyTears 31, emoShame 31, emoAdoration 30, emoShock 30',
    },
    'male': {
      'red armInWorn': 'standScratchHead 78',
      'yellow armInWorn':
          'dramaNails 53, sleep 42, poseArmOnHead 38, '
          'poseArmOnHeadMirror 38, emoNervousLaugh 37, emoBoredom 36, '
          'emoConfusion 36, emoFlirtyWink 36, emoTerror 36, '
          'poseHandsBehindHead 36, dogeza 35, emoPanic 33, '
          'poseHandInHair 31, poseHandInHairMirror 30, wipeBrow 28, '
          'emoTease 26',
      'yellow hairInBody': 'poseArmOnHead 28, poseArmOnHeadMirror 28',
      'yellow wornUnderFloor':
          'fallFaceFirst 29, fallBellySlide 28, fallDespair 27, '
          'fallCollapse 26',
    },
  },
  'low_hat_frog': {
    'female': {
      'red armInWorn': 'standScratchHead 77',
      'yellow armInWorn':
          'poseArmOnHead 47, poseArmOnHeadMirror 47, emoEmbarrassment 46, '
          'emoSleepiness 46, wipeBrow 46, emoCrying 45, emoConfusion 44, '
          'emoNervousLaugh 44, dramaHideFace 43, emoAdoration 43, '
          'emoBoredom 43, emoFlirtyWink 43, emoGrief 43, emoJoyTears 43, '
          'emoPanic 43, emoShame 43, emoShock 43, emoTerror 43, '
          'poseHandsBehindHead 43, emoTease 42, emoDizzy 36, '
          'emoFrustration 36, poseHandInHair 35, poseHandInHairMirror 35, '
          'dogeza 33, poseLookout 31, poseLookoutMirror 31, swagShades 30, '
          'dramaNails 27, sweep 27',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 83, emoConfusion 73, emoNervousLaugh 72, '
          'emoBoredom 69, emoFlirtyWink 69, emoTerror 69, '
          'poseHandsBehindHead 69, poseArmOnHead 68, poseArmOnHeadMirror 68, '
          'poseHandInHair 66, emoPanic 62, poseHandInHairMirror 62',
      'yellow armInWorn':
          'dramaNails 57, sleep 52, emoAdoration 50, emoEmbarrassment 50, '
          'emoShock 50, dramaHideFace 47, emoGrief 47, emoShame 47, '
          'dogeza 46, emoJoyTears 46, emoSleepiness 46, emoCrying 45, '
          'emoTease 44, wipeBrow 41, sweep 31',
      'yellow hairInBody': 'poseArmOnHead 37, poseArmOnHeadMirror 37',
      'yellow wornUnderFloor':
          'koLying 55, fallBackSplash 54, fallThrownBack 54, getUp 54, '
          'fallWornOut 53, stackKnockedOver 53, lie 51, fallBellySlide 46, '
          'fallFaceFirst 46, fallDespair 45, fallCollapse 44, ko 39',
    },
  },
  'low_hat_fur': {
    'female': {
      'red armInWorn':
          'standScratchHead 96, emoConfusion 84, emoNervousLaugh 84, '
          'emoBoredom 83, emoTerror 83, poseHandsBehindHead 83, '
          'emoFlirtyWink 80, dramaHideFace 78, emoCrying 78, emoGrief 78, '
          'emoShame 78, emoSleepiness 78, emoJoyTears 77, emoPanic 74, '
          'emoFrustration 71, emoTease 71, poseArmOnHead 71, '
          'poseArmOnHeadMirror 71, emoDizzy 69, poseHandInHair 61',
      'yellow armInWorn':
          'poseHandInHairMirror 60, wipeBrow 60, poseLookout 59, '
          'poseLookoutMirror 59, poseWallLean 52, poseWallLeanMirror 51, '
          'fall 40, emoAdoration 36, emoShock 36, dogeza 34, lookout 34, '
          'ledgeDrop 33, swagShades 26, sweep 26',
      'yellow hairInBody': 'poseArmOnHeadMirror 29, poseArmOnHead 28, fall 26',
      'yellow underFloor': 'fallDiveOver 27',
      'yellow wornUnderFloor': 'fallFaceFirst 27',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 112, poseArmOnHead 109, poseArmOnHeadMirror 109, '
          'emoNervousLaugh 107, emoConfusion 106, emoBoredom 100, '
          'emoFlirtyWink 100, emoTerror 100, poseHandsBehindHead 100, '
          'poseHandInHair 93, sleep 91, emoPanic 90, '
          'poseHandInHairMirror 87, emoJoyTears 77, emoCrying 76, '
          'dramaHideFace 75, emoGrief 75, emoShame 75, emoSleepiness 74, '
          'emoTease 72, dogeza 65, poseLookout 65, poseLookoutMirror 65, '
          'wipeBrow 65',
      'yellow armInWorn':
          'emoDizzy 53, fall 52, ledgeDrop 46, emoFrustration 42, '
          'lookout 39, poseWallLean 39, poseWallLeanMirror 39, '
          'dramaHairBounce 36, emoGuilt 31',
      'yellow hairInBody':
          'ledgeDrop 42, poseArmOnHeadMirror 38, fall 35, poseArmOnHead 31',
      'yellow wornUnderFloor':
          'fallWornOut 59, fallFaceFirst 58, fallBackSplash 57, '
          'fallDespair 56, fallThrownBack 56, fallBellySlide 55, '
          'fallCollapse 55, stackKnockedOver 55, koLying 53, getUp 51, '
          'lie 46, ko 33',
    },
  },
  'low_hat_jester': {
    'female': {
      'red armInWorn':
          'emoNervousLaugh 99, emoBoredom 98, emoFlirtyWink 98, '
          'emoTerror 98, poseArmOnHead 98, poseArmOnHeadMirror 98, '
          'poseHandInHairMirror 98, poseHandsBehindHead 98, emoConfusion 97, '
          'poseHandInHair 97, emoPanic 94, standScratchHead 79, '
          'ledgeDrop 74, fall 65',
      'yellow armInWorn':
          'wallKickLeft 49, wallKickRight 49, clubCheer 44, bigWave 42, '
          'doubleJump 40, victoryClap 40, chainClubB 37, clapHigh 37, '
          'dramaHairBounce 37, emoTease 29, emoCrying 26, emoJoyTears 26, '
          'emoSleepiness 26',
      'yellow hairInBody': 'clubCheer 32, fall 28, ledgeDrop 28',
    },
    'male': {
      'red armInWorn':
          'emoNervousLaugh 120, poseArmOnHead 120, poseArmOnHeadMirror 120, '
          'emoConfusion 119, poseHandInHairMirror 119, emoBoredom 118, '
          'emoTerror 118, poseHandsBehindHead 118, emoFlirtyWink 117, '
          'poseHandInHair 113, ledgeDrop 103, standScratchHead 98, '
          'clapHigh 84, fall 84, victoryClap 84, bigWave 77, '
          'wallKickLeft 75, wallKickRight 75, clubCheer 72, doubleJump 71, '
          'secondHop 65, emoPanic 63',
      'red wornUnderFloor':
          'fallWornOut 105, stackKnockedOver 100, fallBackSplash 99, '
          'fallThrownBack 99, getUp 93, lie 86, koLying 84, ko 61',
      'yellow armInWorn':
          'chainClubB 48, sleep 44, swordCut 43, mixReach 36, glideHang 34, '
          'victory 26',
      'yellow hairInBody':
          'clubCheer 36, ledgeDrop 35, poseArmOnHead 35, '
          'poseArmOnHeadMirror 35, victoryClap 35, wallKickLeft 35, fall 33, '
          'mixReach 33, wallKickRight 33, clapHigh 31, chainClubB 30, '
          'bigWave 29, doubleJump 29',
      'yellow wornUnderFloor':
          'fallCollapse 52, fallDespair 46, fallFaceFirst 46, revive 46, '
          'fallDiveOver 36, fallBellySlide 31',
    },
  },
  'low_hat_leopard': {
    'female': {
      'red armInWorn': 'standScratchHead 84',
      'yellow armInWorn':
          'emoCrying 51, emoJoyTears 51, emoSleepiness 51, wipeBrow 51, '
          'emoConfusion 50, emoNervousLaugh 50, emoBoredom 49, '
          'emoEmbarrassment 49, emoFlirtyWink 49, emoTease 49, emoTerror 49, '
          'poseHandsBehindHead 49, emoAdoration 47, emoShock 47, '
          'dramaHideFace 46, emoGrief 46, emoShame 46, dogeza 40, '
          'poseArmOnHead 37, poseArmOnHeadMirror 37, emoPanic 36, '
          'swagShades 36, dramaNails 35, emoDizzy 34, emoFrustration 34, '
          'sweep 34, poseHandInHair 32, poseHandInHairMirror 31, '
          'poseLookout 30, poseLookoutMirror 30, poseWallLean 26, '
          'poseWallLeanMirror 26',
      'yellow hairInBody': 'poseArmOnHead 28, poseArmOnHeadMirror 27',
      'yellow underFloor': 'fallDiveOver 27',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 90, dramaNails 66, emoConfusion 65, '
          'emoNervousLaugh 63, emoBoredom 62, emoFlirtyWink 62, '
          'emoTerror 62, poseHandsBehindHead 62, emoAdoration 61, '
          'emoShock 61, poseArmOnHead 61, poseArmOnHeadMirror 61',
      'red wornUnderFloor':
          'koLying 63, getUp 62, fallBackSplash 61, fallThrownBack 61',
      'yellow armInWorn':
          'dogeza 59, emoEmbarrassment 59, sleep 58, emoPanic 55, '
          'poseHandInHair 55, poseHandInHairMirror 52, emoTease 51, '
          'emoSleepiness 47, emoCrying 45, emoJoyTears 45, wipeBrow 43, '
          'dramaHideFace 41, emoGrief 40, emoShame 40, sweep 37, '
          'poseLookout 33, poseLookoutMirror 33, ropeClimb 28',
      'yellow hairInBody': 'poseArmOnHead 42, poseArmOnHeadMirror 42',
      'yellow wornUnderFloor':
          'fallWornOut 60, stackKnockedOver 60, lie 59, fallBellySlide 54, '
          'fallFaceFirst 54, fallDespair 53, fallCollapse 52, ko 48, '
          'revive 34',
    },
  },
  'low_hat_melon': {
    'female': {
      'red armInWorn': 'standScratchHead 79',
      'yellow armInWorn':
          'emoPanic 46, emoNervousLaugh 41, emoBoredom 39, emoConfusion 39, '
          'emoFlirtyWink 39, emoTerror 39, poseHandsBehindHead 39, '
          'dramaHideFace 37, emoCrying 37, emoGrief 37, emoJoyTears 37, '
          'emoShame 37, emoSleepiness 37, emoTease 37, poseArmOnHead 34, '
          'poseArmOnHeadMirror 34, wipeBrow 31, emoDizzy 29, '
          'emoFrustration 29, poseHandInHair 28, poseHandInHairMirror 27',
      'yellow sleeveInHead': 'dead 27',
      'yellow underFloor': 'fallDiveOver 39, fallThrownBack 32, getUp 31',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 85, poseArmOnHead 77, poseArmOnHeadMirror 77',
      'yellow armInWorn':
          'emoConfusion 54, emoNervousLaugh 54, sleep 52, emoBoredom 43, '
          'emoFlirtyWink 43, emoTerror 43, poseHandsBehindHead 43, '
          'emoPanic 38, poseHandInHair 38, poseHandInHairMirror 38, '
          'dogeza 29, emoTease 29, wipeBrow 27',
      'yellow hairInBody': 'poseArmOnHead 36, poseArmOnHeadMirror 36',
    },
  },
  'low_hat_pompom': {
    'female': {
      'red armInWorn': 'standScratchHead 70',
      'yellow armInWorn':
          'poseArmOnHead 49, poseArmOnHeadMirror 49, emoPanic 39, '
          'emoCrying 37, emoJoyTears 37, emoSleepiness 37, emoTease 35, '
          'dramaHideFace 34, emoGrief 34, emoShame 34, emoNervousLaugh 33, '
          'emoBoredom 31, emoConfusion 31, emoFlirtyWink 31, emoTerror 31, '
          'poseHandsBehindHead 31, wipeBrow 29',
      'yellow underFloor': 'fallDiveOver 26',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 79, poseArmOnHeadMirror 79, standScratchHead 79',
      'yellow armInWorn':
          'emoConfusion 50, sleep 44, emoBoredom 43, emoFlirtyWink 43, '
          'emoNervousLaugh 43, emoTerror 43, poseHandsBehindHead 43, '
          'emoPanic 36, poseHandInHair 36, poseHandInHairMirror 36, '
          'emoTease 31',
      'yellow hairInBody': 'poseArmOnHead 35, poseArmOnHeadMirror 35',
    },
  },
  'low_hat_propeller': {
    'female': {
      'red armInWorn': 'standScratchHead 71',
      'yellow armInWorn':
          'wipeBrow 60, emoEmbarrassment 46, dramaHideFace 36, '
          'emoAdoration 36, emoCrying 36, emoGrief 36, emoJoyTears 36, '
          'emoShame 36, emoShock 36, emoSleepiness 36, emoTease 36, '
          'dogeza 28, emoConfusion 27, emoNervousLaugh 27, swagShades 27',
      'yellow wornUnderFloor': 'fallFaceFirst 42',
    },
    'male': {
      'red armInWorn': 'standScratchHead 76',
      'red wornUnderFloor': 'fallFaceFirst 63, fallBellySlide 61',
      'yellow armInWorn':
          'dogeza 59, poseArmOnHead 58, poseArmOnHeadMirror 58, '
          'dramaNails 54, emoAdoration 39, emoEmbarrassment 39, emoShock 39, '
          'wipeBrow 39, emoConfusion 37, emoNervousLaugh 37, '
          'poseHandInHair 35, emoBoredom 34, emoFlirtyWink 34, emoTerror 34, '
          'poseHandsBehindHead 34, sleep 31',
      'yellow hairInBody': 'fall 34, poseArmOnHead 28, poseArmOnHeadMirror 28',
      'yellow wornUnderFloor': 'fallDespair 58, fallCollapse 56',
    },
  },
  'low_hat_riding': {
    'female': {
      'red armInWorn': 'standScratchHead 69',
      'yellow armInWorn':
          'wipeBrow 51, emoCrying 42, emoJoyTears 42, emoSleepiness 42, '
          'emoTease 41, dramaHideFace 38, emoEmbarrassment 38, emoGrief 38, '
          'emoShame 38, emoAdoration 37, emoShock 37, emoConfusion 36, '
          'emoBoredom 35, emoFlirtyWink 35, emoNervousLaugh 35, '
          'emoTerror 35, poseHandsBehindHead 35, emoPanic 34, emoDizzy 32, '
          'emoFrustration 32, poseArmOnHead 31, poseArmOnHeadMirror 31, '
          'poseLookout 26, poseLookoutMirror 26',
    },
    'male': {
      'red armInWorn': 'standScratchHead 74',
      'yellow armInWorn':
          'emoNervousLaugh 59, poseArmOnHead 59, poseArmOnHeadMirror 59, '
          'emoConfusion 58, emoBoredom 53, emoFlirtyWink 53, emoTerror 53, '
          'poseHandsBehindHead 53, poseHandInHair 50, dramaNails 49, '
          'emoPanic 49, poseHandInHairMirror 46, sleep 45, emoJoyTears 40, '
          'emoSleepiness 40, emoCrying 39, emoTease 38, dramaHideFace 37, '
          'emoGrief 37, emoShame 37',
      'yellow hairInBody': 'poseArmOnHead 34, poseArmOnHeadMirror 34',
      'yellow wornUnderFloor':
          'fallFaceFirst 29, fallBellySlide 28, fallDespair 27, '
          'fallCollapse 26',
    },
  },
  'low_hat_sailor': {
    'female': {
      'yellow armInWorn':
          'standScratchHead 43, emoConfusion 33, emoCrying 32, '
          'emoNervousLaugh 32, emoSleepiness 32, emoTease 32, emoBoredom 31, '
          'emoTerror 31, poseHandsBehindHead 31, emoFlirtyWink 30, '
          'emoJoyTears 30, dramaHideFace 27, emoGrief 27, emoShame 27',
    },
    'male': {
      'yellow armInWorn':
          'poseArmOnHead 48, poseArmOnHeadMirror 48, emoNervousLaugh 46, '
          'emoConfusion 45, standScratchHead 42, emoBoredom 41, '
          'emoFlirtyWink 41, emoTerror 41, poseHandsBehindHead 41, '
          'emoPanic 38, poseHandInHair 38, sleep 38, poseHandInHairMirror 33',
      'yellow hairInBody': 'poseArmOnHead 38, poseArmOnHeadMirror 38',
    },
  },
  'low_hat_straw': {
    'female': {
      'yellow armInWorn':
          'standScratchHead 57, emoJoyTears 48, emoTease 48, emoCrying 47, '
          'emoSleepiness 47, wipeBrow 47, dramaHideFace 41, emoGrief 41, '
          'emoShame 41, dogeza 36, emoAdoration 36, emoEmbarrassment 36, '
          'emoShock 36, swagShades 36, emoNervousLaugh 31, emoConfusion 30, '
          'emoBoredom 26, emoFlirtyWink 26, emoTerror 26, '
          'poseHandsBehindHead 26',
      'yellow wornUnderFloor':
          'fallFaceFirst 46, fallCollapse 40, fallDespair 39, '
          'fallBellySlide 36',
    },
    'male': {
      'red wornUnderFloor':
          'fallBackSplash 87, fallThrownBack 86, fallWornOut 86, koLying 85, '
          'stackKnockedOver 84, getUp 83, lie 79, fallFaceFirst 77, '
          'fallBellySlide 76, fallDespair 76, fallCollapse 74, ko 67',
      'yellow armInWorn':
          'dogeza 59, sleep 59, standScratchHead 58, emoConfusion 42, '
          'emoNervousLaugh 41, poseArmOnHead 41, poseArmOnHeadMirror 41, '
          'emoEmbarrassment 39, wipeBrow 39, emoBoredom 37, '
          'emoFlirtyWink 37, emoTerror 37, poseHandsBehindHead 37, '
          'dramaHideFace 35, emoCrying 35, emoDizzy 35, emoFrustration 35, '
          'emoGrief 35, emoJoyTears 35, emoPanic 35, emoShame 35, '
          'emoSleepiness 35, emoTease 35, poseHandInHair 35, '
          'poseHandInHairMirror 35, poseWallLean 35, poseWallLeanMirror 35, '
          'ropeClimb 35, swagShades 35, emoAdoration 32, emoShock 32',
      'yellow hairInBody':
          'ropeClimb 35, poseArmOnHead 33, poseArmOnHeadMirror 33',
      'yellow wornUnderFloor': 'revive 53, fallDiveOver 33',
    },
  },
  'low_hat_sun_huge': {
    'female': {
      'red armInWorn': 'standScratchHead 62',
      'red wornUnderFloor':
          'fallCollapse 118, fallDespair 118, fallFaceFirst 118, '
          'fallBellySlide 112, dogeza 72',
      'yellow armInWorn':
          'emoNervousLaugh 52, wipeBrow 52, emoConfusion 51, dogeza 42, '
          'dramaHideFace 42, emoAdoration 42, emoCrying 42, emoGrief 42, '
          'emoJoyTears 42, emoShame 42, emoShock 42, emoSleepiness 42, '
          'emoTease 42, swagShades 41, sweep 41, emoEmbarrassment 40, '
          'ropeClimb 40, cough 39, gestSalute 36, binocularsLook 31, '
          'chainClubB 31, clubCheer 31, emoBoredom 31, emoDizzy 31, '
          'emoFlirtyWink 31, emoFrustration 31, emoPanic 31, emoTerror 31, '
          'fall 31, fallSlipFeetUp 31, fallTripReach 31, lookout 31, '
          'poseArmOnHead 31, poseArmOnHeadMirror 31, poseHandInHair 31, '
          'poseHandInHairMirror 31, poseHandsBehindHead 31, poseWallLean 31, '
          'poseWallLeanMirror 31, sleep 31, swordCut 31, wallClimb 31, '
          'wipeGlass 31, ledgeClimbUp 27',
      'yellow hairInBody':
          'clubCheer 29, ledgeClimbUp 28, emoBoredom 27, doubleJump 26, '
          'emoTerror 26, fall 26',
      'yellow wornUnderFloor':
          'koLying 58, dead 56, revive 55, fallBackSplash 54, '
          'fallWornOut 53, ko 52, fallThrownBack 51, stackKnockedOver 49, '
          'fallDiveOver 36, getUp 34, lie 32',
    },
    'male': {
      'red armInWorn': 'standScratchHead 69, sleep 61',
      'red wornUnderFloor':
          'fallBackSplash 166, fallWornOut 166, fallThrownBack 165, '
          'stackKnockedOver 163, fallCollapse 161, koLying 161, '
          'fallDespair 160, fallFaceFirst 160, fallBellySlide 155, '
          'getUp 151, lie 145, ko 141, revive 127, fallDiveOver 104, '
          'dead 79, fallSlipFeetUp 69, dogeza 67',
      'yellow armInWorn':
          'poseArmOnHead 53, poseArmOnHeadMirror 53, dogeza 48, '
          'emoCrying 48, emoDizzy 48, emoFrustration 48, emoJoyTears 48, '
          'emoSleepiness 48, ropeClimb 48, dramaHideFace 47, emoGrief 47, '
          'emoShame 47, emoTease 47, poseWallLean 47, poseWallLeanMirror 47, '
          'swagShades 47, wipeBrow 47, emoEmbarrassment 46, emoAdoration 40, '
          'emoShock 39, emoConfusion 37, emoNervousLaugh 37, chainClubB 36, '
          'clubCheer 36, emoPanic 36, fall 36, fallSlipFeetUp 36, '
          'fallTripReach 36, gestSalute 36, ledgeDrop 36, ledgeHang 36, '
          'ledgeShimmyRight 36, lookout 36, poseHandInHair 36, '
          'poseHandInHairMirror 36, poseLookout 36, poseLookoutMirror 36, '
          'swordCut 36, wallClimb 36, ledgeShimmyLeft 35, cough 34, '
          'binocularsLook 32, dramaNails 31, sweep 31, emoBoredom 30, '
          'emoFlirtyWink 30, emoTerror 30, poseHandsBehindHead 30, '
          'ledgeClimbUp 26, wipeGlass 26',
      'yellow hairInBody':
          'ledgeShimmyLeft 43, ledgeShimmyRight 40, emoTerror 38, '
          'fallTripReach 38, ledgeHang 38, emoConfusion 37, emoBoredom 35, '
          'confused 34, ledgeGrab 34, ropeClimb 32, standStretch 32, '
          'ledgeDrop 31, glideHang 30, poseLookoutMirror 30, swordCut 30, '
          'wallClimb 30, clubCheer 29, dead 29, ledgeClimbUp 29, '
          'summonShimmy 29, dramaCartwheel 28, lookout 28, poseLookout 28, '
          'limitStarfall 27, poseArmOnHead 27, poseArmOnHeadMirror 27, '
          'poseHandsBehindHead 27',
    },
  },
  'low_hat_taco': {
    'female': {
      'red armInWorn':
          'emoConfusion 120, emoNervousLaugh 118, emoBoredom 112, '
          'emoFlirtyWink 112, emoTerror 112, poseHandsBehindHead 112, '
          'standScratchHead 108, poseArmOnHeadMirror 104, poseArmOnHead 87, '
          'dramaHideFace 84, emoCrying 84, emoDizzy 84, emoFrustration 84, '
          'emoGrief 84, emoJoyTears 84, emoShame 84, emoSleepiness 84, '
          'poseLookout 84, poseLookoutMirror 84, poseWallLean 84, '
          'poseWallLeanMirror 84, poseHandInHair 75, '
          'poseHandInHairMirror 73, wipeBrow 73, lookout 66, emoPanic 61',
      'yellow armInWorn': 'emoTease 60, dramaHairBounce 57, swagShades 36',
      'yellow wornUnderFloor': 'fallFaceFirst 48',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 151, poseArmOnHeadMirror 151, emoBoredom 147, '
          'emoFlirtyWink 147, emoTerror 147, poseHandsBehindHead 147, '
          'emoConfusion 146, emoNervousLaugh 146, standScratchHead 135, '
          'dramaHideFace 111, emoCrying 111, emoGrief 111, emoJoyTears 111, '
          'emoShame 111, emoSleepiness 111, poseHandInHair 111, '
          'poseHandInHairMirror 105, dogeza 86, emoTease 86, poseLookout 86, '
          'poseLookoutMirror 86, lookout 76, emoPanic 74, emoDizzy 71, '
          'emoFrustration 71, poseWallLean 62, poseWallLeanMirror 62, '
          'wipeBrow 62',
      'red wornUnderFloor':
          'fallWornOut 115, stackKnockedOver 108, fallBackSplash 107, '
          'fallThrownBack 107, getUp 100, lie 92, koLying 88, '
          'fallFaceFirst 74, ko 63',
      'yellow armInWorn': 'sleep 39',
      'yellow hairInBody': 'poseArmOnHead 34, poseArmOnHeadMirror 33',
      'yellow wornUnderFloor':
          'fallBellySlide 58, fallDespair 54, fallCollapse 50, revive 47, '
          'fallDiveOver 39',
    },
  },
  'low_hat_toadstool': {
    'female': {
      'red armInWorn': 'standScratchHead 81',
      'yellow armInWorn':
          'dramaHideFace 56, emoAdoration 56, emoEmbarrassment 56, '
          'emoGrief 56, emoShame 56, emoShock 56, emoTease 56, wipeBrow 56, '
          'poseArmOnHeadMirror 42, poseArmOnHead 38, cough 34, dogeza 34, '
          'emoCrying 34, emoJoyTears 34, emoPanic 34, emoSleepiness 34, '
          'fall 34, gestSalute 34, ledgeDrop 34, poseHandInHair 34, '
          'poseHandInHairMirror 34, swagShades 34, sweep 34, clubCheer 30, '
          'emoNervousLaugh 27, emoConfusion 26',
      'yellow wornUnderFloor':
          'fallFaceFirst 56, fallCollapse 51, fallDespair 51, '
          'fallBellySlide 46',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 82, poseArmOnHead 71, poseArmOnHeadMirror 71',
      'red wornUnderFloor':
          'fallBackSplash 100, fallThrownBack 100, koLying 100, '
          'fallWornOut 99, getUp 99, stackKnockedOver 99, lie 96, '
          'fallFaceFirst 90, fallBellySlide 88, fallCollapse 88, '
          'fallDespair 88, ko 83, revive 69',
      'yellow armInWorn':
          'dogeza 60, emoAdoration 60, emoShock 60, wipeBrow 60, '
          'emoEmbarrassment 58, dramaNails 53, emoConfusion 50, '
          'emoNervousLaugh 50, emoBoredom 47, emoFlirtyWink 47, '
          'emoTerror 47, poseHandsBehindHead 47, dramaHideFace 36, '
          'emoCrying 36, emoDizzy 36, emoFrustration 36, emoGrief 36, '
          'emoJoyTears 36, emoPanic 36, emoShame 36, emoSleepiness 36, '
          'emoTease 36, ledgeDrop 36, poseHandInHair 36, '
          'poseHandInHairMirror 36, ropeClimb 36, sleep 36, sweep 36, '
          'swordCut 36, swagShades 33, fall 31, wallClimb 28, clubCheer 27',
      'yellow hairInBody':
          'ropeClimb 38, poseArmOnHead 32, poseArmOnHeadMirror 28, '
          'swordCut 28',
      'yellow wornUnderFloor': 'fallDiveOver 52',
    },
  },
  'low_hat_top_low': {
    'female': {
      'yellow armInWorn':
          'emoPanic 50, poseArmOnHead 48, poseArmOnHeadMirror 48, '
          'emoCrying 46, emoJoyTears 46, emoSleepiness 46, dramaHideFace 45, '
          'emoGrief 45, emoShame 45, emoConfusion 43, emoNervousLaugh 43, '
          'poseHandInHair 42, emoBoredom 41, emoFlirtyWink 41, emoTerror 41, '
          'poseHandInHairMirror 41, poseHandsBehindHead 41, poseLookout 40, '
          'poseLookoutMirror 40, standScratchHead 40, emoDizzy 39, '
          'emoFrustration 39, emoTease 35, wipeBrow 35, poseWallLean 27, '
          'poseWallLeanMirror 27',
      'yellow hairInBody': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 76, poseArmOnHeadMirror 76, emoBoredom 74, '
          'emoFlirtyWink 74, emoNervousLaugh 74, emoTerror 74, '
          'poseHandsBehindHead 74, emoConfusion 73, poseHandInHair 69, '
          'poseHandInHairMirror 67',
      'yellow armInWorn':
          'emoPanic 60, emoCrying 52, sleep 52, dramaHideFace 51, '
          'emoGrief 51, emoJoyTears 51, emoShame 51, emoSleepiness 50, '
          'emoTease 45, standScratchHead 45, dogeza 36, emoDizzy 36, '
          'emoFrustration 36, ledgeDrop 36, poseLookout 36, '
          'poseLookoutMirror 36, wipeBrow 36, fall 27',
      'yellow hairInBody': 'poseArmOnHead 40, poseArmOnHeadMirror 40, fall 26',
      'yellow wornUnderFloor':
          'fallWornOut 49, fallBackSplash 46, fallThrownBack 46, '
          'stackKnockedOver 46, getUp 44, koLying 41, lie 39, '
          'fallFaceFirst 36, fallDespair 35, fallCollapse 34, '
          'fallBellySlide 33',
    },
  },
  'low_hat_topper': {
    'female': {
      'red armInWorn':
          'poseArmOnHeadMirror 107, poseArmOnHead 96, '
          'poseHandInHairMirror 87, emoPanic 72, poseHandInHair 67',
      'yellow armInWorn':
          'fall 45, emoConfusion 39, emoNervousLaugh 39, emoCrying 37, '
          'emoSleepiness 37, emoBoredom 36, emoFlirtyWink 36, '
          'emoJoyTears 36, emoTerror 36, poseHandsBehindHead 36, '
          'standScratchHead 36, dramaHideFace 35, emoGrief 35, emoShame 35, '
          'emoTease 35, wipeBrow 35, poseLookout 32, poseLookoutMirror 32, '
          'emoFrustration 28, emoDizzy 27',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHeadMirror 140, poseArmOnHead 129, '
          'poseHandInHairMirror 91, emoConfusion 76, emoNervousLaugh 74, '
          'emoBoredom 72, emoFlirtyWink 72, emoTerror 72, poseHandInHair 72, '
          'poseHandsBehindHead 72, fall 63',
      'red wornUnderFloor':
          'fallBackSplash 63, fallWornOut 63, fallThrownBack 62, getUp 61, '
          'stackKnockedOver 61',
      'yellow armInWorn':
          'emoPanic 56, standScratchHead 44, sleep 42, dogeza 38, '
          'emoCrying 38, emoJoyTears 38, emoSleepiness 38, emoTease 38, '
          'wipeBrow 38, ledgeDrop 37, dramaHideFace 35, emoGrief 35, '
          'emoShame 35, clapHigh 33, victoryClap 30',
      'yellow hairInBody': 'poseArmOnHeadMirror 42, poseArmOnHead 37, fall 30',
      'yellow wornUnderFloor':
          'koLying 60, lie 56, fallFaceFirst 53, fallDespair 52, '
          'fallBellySlide 51, fallCollapse 51, ko 42, revive 28',
    },
  },
  'low_hat_trucker': {
    'female': {
      'red armInWorn': 'standScratchHead 75, wipeBrow 64, emoTease 62',
      'yellow armInWorn':
          'dramaHideFace 56, emoCrying 56, emoGrief 56, emoJoyTears 56, '
          'emoShame 56, emoSleepiness 56, emoEmbarrassment 47, '
          'emoAdoration 46, emoShock 46, emoBoredom 41, emoConfusion 41, '
          'emoFlirtyWink 41, emoTerror 41, poseHandsBehindHead 41, '
          'emoNervousLaugh 40, emoPanic 33, swagShades 33, dogeza 29, '
          'poseArmOnHead 29, poseArmOnHeadMirror 29, emoDizzy 28, '
          'emoFrustration 28',
      'yellow wornUnderFloor': 'fallFaceFirst 43, fallBellySlide 26',
    },
    'male': {
      'red armInWorn': 'standScratchHead 85',
      'red wornUnderFloor': 'fallFaceFirst 65, fallBellySlide 63',
      'yellow armInWorn':
          'dogeza 58, emoNervousLaugh 58, poseArmOnHead 58, '
          'poseArmOnHeadMirror 58, emoConfusion 56, dramaNails 54, '
          'emoBoredom 51, emoEmbarrassment 51, emoFlirtyWink 51, '
          'emoTerror 51, poseHandsBehindHead 51, emoPanic 50, '
          'emoAdoration 49, emoShock 49, poseHandInHair 48, '
          'poseHandInHairMirror 46, sleep 46, wipeBrow 41, emoDizzy 35, '
          'emoTease 34, emoSleepiness 31, emoCrying 28, emoJoyTears 27',
      'yellow hairInBody': 'poseArmOnHead 34, poseArmOnHeadMirror 34',
      'yellow wornUnderFloor': 'fallDespair 60, fallCollapse 58',
    },
  },
  'low_jacket_blouson': {
    'female': {
      'red armInTrunk':
          'swimOut 70, ledgeJumpUpRun 67, lie 64, ledgeQuickUp 62',
      'red sleeveInHead': 'dead 63',
      'yellow armInHead':
          'poseArmOnHead 55, poseArmOnHeadMirror 54, ledgeDrop 43',
      'yellow armInLeg': 'swimOut 36',
      'yellow armInTrunk':
          'robot 60, ledgeJumpUp 59, dead 55, ledgeQuickUpRun 55, '
          'ropeClimb 52, pushUp 37',
      'yellow handInHand':
          'energyRecoil 51, mixReach 49, energyHold 44, ropeClimb 44, '
          'energyFire 42, standArmsCrossed 41, standCrossedRock 33',
    },
    'male': {
      'red armInTrunk':
          'swimOut 83, ledgeQuickUp 71, ledgeJumpUp 70, ledgeJumpUpRun 67, '
          'lie 67, robot 67',
      'yellow armInHead':
          'poseArmOnHead 54, poseArmOnHeadMirror 54, ledgeDrop 46',
      'yellow armInLeg': 'swimOut 40',
      'yellow armInTrunk':
          'ledgeQuickUpRun 60, dead 58, ropeClimb 39, pushUp 38, wallClimb 34',
      'yellow handInHand':
          'energyHold 54, energyFire 53, energyRecoil 52, ropeClimb 48, '
          'mixReach 41, stance 36',
      'yellow hemInLeg':
          'poseSitBack 34, kickHighRound 30, limitOverdrive 28, partyCrawl 27',
      'yellow sleeveInHead': 'ropeClimb 31',
    },
  },
  'low_jacket_fitted': {
    'female': {'yellow handInHand': 'poseHemKickMirror 27'},
    'male': {
      'yellow handInHand': 'standCrossedRock 35, standArmsCrossed 29',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_jacket_houndstooth': {
    'female': {},
    'male': {
      'yellow handInHand': 'poseArmsFoldedMirror 28, emoHollowDread 27',
      'yellow hemInLeg': 'wallClimb 35, ledgeClimbUp 31, limitOverdrive 28',
    },
  },
  'low_jacket_knit_zip': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 44, ledgeQuickUp 40, ledgeJumpUp 32, lie 26, robot 26',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'ledgeQuickUp 57, swimOut 57, ledgeJumpUp 48, ledgeJumpUpRun 43, '
          'lie 40, robot 40, sofaFlop 29, ledgeQuickUpRun 27',
      'yellow hemInLeg':
          'wallClimb 38, repairCrouch 34, kickHighRound 30, '
          'kneelChildTalk 29, limitOverdrive 28, partyCrawl 28, '
          'kickSideDouble 26',
    },
  },
  'low_jacket_puffer_leather': {
    'female': {
      'red armInTrunk': 'swimOut 65',
      'yellow armInHead': 'poseArmOnHead 48, poseArmOnHeadMirror 48',
      'yellow armInLeg': 'swimOut 30',
      'yellow armInTrunk':
          'ledgeJumpUp 58, ledgeQuickUp 58, lie 58, robot 54, '
          'ledgeJumpUpRun 53, ledgeQuickUpRun 43, dead 42, ropeClimb 40, '
          'pushUp 27',
      'yellow handInHand':
          'energyHold 38, energyRecoil 37, ropeClimb 37, energyFire 35, '
          'mixReach 35, standArmsCrossed 28',
      'yellow sleeveInHead': 'dead 51',
    },
    'male': {
      'red armInTrunk':
          'swimOut 82, ledgeJumpUp 68, ledgeQuickUp 68, robot 66, lie 65, '
          'ledgeJumpUpRun 62',
      'yellow armInHead':
          'poseArmOnHead 45, poseArmOnHeadMirror 45, ledgeDrop 30',
      'yellow armInLeg': 'swimOut 38',
      'yellow armInTrunk':
          'ledgeQuickUpRun 54, dead 51, ropeClimb 43, wallClimb 37, pushUp 35',
      'yellow handInHand':
          'ropeClimb 43, energyHold 38, energyFire 37, energyRecoil 36, '
          'standArmsCrossed 27',
      'yellow hemInLeg':
          'repairCrouch 32, wallClimb 28, ledgeClimbUp 27, kickHighRound 26, '
          'limitOverdrive 26',
    },
  },
  'low_jacket_tuxedo': {
    'female': {
      'yellow armInTrunk':
          'swimOut 47, ledgeQuickUp 43, ledgeJumpUp 35, robot 30, lie 28',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 34, ledgeQuickUp 33',
      'yellow handInHand': 'standCrossedRock 31',
      'yellow hemInLeg':
          'kickHighRound 40, wallClimb 31, limitOverdrive 28, ledgeClimbUp 26',
    },
  },
  'low_jacket_wind': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 39, poseArmOnHeadMirror 37',
      'yellow armInTrunk':
          'swimOut 53, ledgeQuickUp 48, ledgeJumpUp 44, ledgeJumpUpRun 38, '
          'robot 38, lie 36, sofaFlop 26',
      'yellow handInHand':
          'standArmsCrossed 30, energyFire 29, energyHold 29, '
          'energyRecoil 27, ropeClimb 27',
      'yellow sleeveInHead': 'dead 36',
    },
    'male': {
      'red armInTrunk': 'swimOut 68',
      'yellow armInHead': 'poseArmOnHead 40, poseArmOnHeadMirror 39',
      'yellow armInLeg': 'swimOut 29',
      'yellow armInTrunk':
          'ledgeQuickUp 60, ledgeJumpUp 58, robot 52, lie 51, '
          'ledgeJumpUpRun 49, ledgeQuickUpRun 34, sofaFlop 33, dead 30, '
          'lookDownEdge 26',
      'yellow handInHand': 'energyFire 35, energyHold 35, ropeClimb 33',
      'yellow hemInLeg':
          'wallClimb 41, repairCrouch 36, kneelChildTalk 32, '
          'kickHighRound 31, partyCrawl 29, limitOverdrive 28, '
          'kickSideDouble 27, shortDropBounce 26',
    },
  },
  'low_jacket_work': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk':
          'swimOut 39, ledgeQuickUp 35, hatchOut 27, hatchIn 26, '
          'ledgeJumpUp 26',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 52, ledgeQuickUp 51, ledgeJumpUp 43, robot 36, lie 35',
      'yellow hemInLeg':
          'dramaCartwheel 54, wallClimb 49, kneelChildTalk 42, '
          'kickSideDouble 40, kickHighRound 37, shortDropBounce 34, '
          'repairCrouch 33, ledgeClimbUp 28, limitOverdrive 28, '
          'kneelChildUp 26, kneelToChild 26',
    },
  },
  'low_jeans_striped': {
    'female': {
      'yellow armInLeg': 'swimOut 27',
      'yellow legInLeg':
          'breakCross 39, riverKnees 34, brooklyn 29, dodgeStep 26, '
          'poseWallLean 26',
    },
    'male': {
      'yellow armInLeg': 'swimOut 48',
      'yellow hemInLeg': 'kneelChildTalk 28, shortDropBounce 27',
      'yellow legInLeg': 'sleep 31, riverKnees 29, breakCross 28',
    },
  },
  'low_jumper_balloon': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 42, poseArmOnHeadMirror 40',
      'yellow armInTrunk':
          'swimOut 53, ledgeQuickUp 49, ledgeJumpUp 41, lie 36, robot 36, '
          'ledgeJumpUpRun 35, ropeClimb 31',
      'yellow handInHand':
          'energyHold 32, energyFire 31, energyRecoil 31, ropeClimb 28, '
          'standCrossedRock 28, standArmsCrossed 27, mixReach 26',
      'yellow sleeveInHead': 'dead 39',
    },
    'male': {
      'red armInTrunk': 'swimOut 66, ledgeQuickUp 65',
      'yellow armInHead': 'poseArmOnHead 43, poseArmOnHeadMirror 43',
      'yellow armInLeg': 'swimOut 32',
      'yellow armInTrunk':
          'ledgeJumpUp 56, robot 51, lie 48, ledgeJumpUpRun 41, '
          'ledgeQuickUpRun 38, sofaFlop 35, dead 31',
      'yellow handInHand':
          'energyFire 35, ropeClimb 35, energyHold 34, standArmsCrossed 31, '
          'energyRecoil 29',
      'yellow hemInLeg':
          'wallClimb 39, repairCrouch 35, boxPickUp 28, boxPutDown 28, '
          'hatchIn 28, limitOverdrive 28, kickHighRound 27',
    },
  },
  'low_jumper_cricket': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 28, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 36, hatchOut 33, ledgeQuickUp 31, hatchIn 27',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 49, ledgeQuickUp 48, ledgeJumpUp 40, robot 33, lie 32',
      'yellow hemInLeg':
          'wallClimb 40, kickHighRound 36, ledgeClimbUp 30, repairCrouch 30, '
          'limitOverdrive 28, shortDropBounce 27',
    },
  },
  'low_jumper_shirt': {
    'female': {},
    'male': {
      'yellow armInTrunk': 'swimOut 27',
      'yellow handInHand': 'poseArmsFolded 28',
      'yellow hemInLeg':
          'ledgeClimbUp 38, wallClimb 35, limitOverdrive 28, hatchIn 27, '
          'kickHighRound 26, kneelChildTalk 26',
    },
  },
  'low_knit_foldover': {
    'female': {
      'yellow handInHand':
          'emoContempt 35, emoHollowDread 35, emoUnimpressed 35, '
          'leanWall 35, poseArmsFolded 35, poseArmsFoldedMirror 35',
    },
    'male': {'yellow handInHand': 'standCrossedRock 41, standArmsCrossed 36'},
  },
  'low_knit_vee_loose': {
    'female': {
      'yellow armInTrunk':
          'ledgeQuickUp 39, swimOut 39, robot 32, ledgeJumpUp 31, lie 28, '
          'ledgeQuickUpRun 27',
      'yellow hemInLeg':
          'emoSulk 35, wallClimb 31, shortDropBounce 27, repairCrouch 26',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 28, ledgeQuickUp 27',
      'yellow hemInLeg':
          'kickHighRound 45, wallClimb 44, kickSideDouble 37, partyCrawl 29, '
          'limitOverdrive 28, repairCrouch 27, hatchIn 26, kickSpinHigh 26, '
          'shortDropBounce 26',
    },
  },
  'low_rugby': {
    'female': {
      'yellow armInTrunk': 'hatchOut 26, swimOut 26',
      'yellow hemInLeg': 'wallClimb 34',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 40, ledgeQuickUp 39, ledgeJumpUp 31',
      'yellow handInHand': 'standCrossedRock 39',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 33, ledgeClimbUp 28, '
          'limitOverdrive 28, partyCrawl 27',
    },
  },
  'low_sailor_crop': {
    'female': {},
    'male': {'yellow handInHand': 'poseArmsFoldedMirror 32'},
  },
  'low_shoe_drips': {'female': {}, 'male': {}},
  'low_shoe_fisherman': {'female': {}, 'male': {}},
  'low_shoe_lattice': {'female': {}, 'male': {}},
  'low_shoe_light': {
    'female': {'yellow legInLeg': 'smurf 28'},
    'male': {},
  },
  'low_shoe_loafer': {'female': {}, 'male': {}},
  'low_shoe_ribbed': {'female': {}, 'male': {}},
  'low_shoe_slingback': {'female': {}, 'male': {}},
  'low_shoe_sport_sandal': {'female': {}, 'male': {}},
  'low_shoe_strapped': {'female': {}, 'male': {}},
  'low_shoe_toes': {'female': {}, 'male': {}},
  'low_shorts_board': {'female': {}, 'male': {}},
  'low_shorts_gym': {'female': {}, 'male': {}},
  'low_shorts_sailor': {'female': {}, 'male': {}},
  'low_shrug_fleece': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow armInTrunk': 'swimOut 28, ledgeQuickUp 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 27',
      'yellow armInTrunk': 'swimOut 35, ledgeQuickUp 34',
      'yellow handInHand': 'standCrossedRock 30, ropeClimb 28',
    },
  },
  'low_skirt_bow': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 215, fallDiveOver 213, kickSpinHigh 207, '
          'kickFront 175, dogeza 93, bedGetIn 92, poseSitBack 92, '
          'fallCurlUp 91, kickKungFu 91, bedGetUp 90, offBalance 90, '
          'kickSpinBack 89, crawl 88, jumpBigForward 88, longJump 87, '
          'runCrash 87, dramaSplits 86, ladderClimb 86, fallThrownBack 85, '
          'groundPoundStart 85, hatchOut 85, repairCrouch 84, hatchIn 83, '
          'fallSlipFeetUp 82, kickSnap 82, boxPickUp 81, standUp 81, '
          'boxPutDown 80, partyCrawl 79, pushUp 79, shortSpinDrop 79, '
          'fallSlipGetUp 76, groundPoundLand 76, wallClimb 76, fall 75, '
          'doubleJump 74, fallWornOut 74, seizaBow 74, sit 74, landHard 71, '
          'wallKickRight 70, stoolDrink 68, secondHop 66, stoolIdle 66, '
          'stoolOff 65, benchSit 63, benchUp 63, stoolSit 63, '
          'wallKickLeft 63, boxDuck 62, stackGetUp 62, fallKneesHands 60, '
          'getUp 60, ladderClimbTop 59, stackKnockedOver 56',
      'yellow clothOffFloor':
          'landHard 184, emoGrief 133, seizaBow 114, dogeza 113, crawl 111, '
          'fallSlipGetUp 100, kneel 96, fallCollapse 90, emoLoneliness 88, '
          'fallKneesHands 79, fallFaceFirst 72, sadKneel 67, partyCrawl 63',
      'yellow legThroughCloth':
          'minePlace 50, jumpBig 49, fallBuckle 48, poseSitBackMirror 48, '
          'sofaFlop 48, lie 43, kneelChildTalk 42, kneelToChild 42, '
          'kneelChildUp 41, dramaHairToss 39, revive 33, kneel 31, '
          'kickHighRound 30, kickJump 25, fallBellySlide 23, '
          'shortKickSpin 23, shortDropBounce 21, dead 20, fallFaceFirst 20, '
          'fallTripReach 19, emoGrief 16, emoSulk 13, fallCollapse 13, '
          'runningMan 13',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 238, kickSpinHigh 210, kickFront 166, dogeza 96, '
          'poseSitBackMirror 95, stackGetUp 95, bedGetUp 94, hatchIn 94, '
          'hatchOut 94, ladderClimbTop 94, groundPoundLand 93, '
          'poseSitBack 93, bedGetIn 92, doubleJump 92, getUp 92, '
          'groundPoundStart 92, lie 92, offBalance 92, runCrash 92, '
          'wallKickLeft 92, benchSit 89, benchUp 89, fallCurlUp 89, '
          'wallClimb 87, fallSlipFeetUp 86, kickKungFu 86, shortSpinDrop 85, '
          'fallThrownBack 84, standUp 84, boxPickUp 83, boxPutDown 83, '
          'stoolOff 83, fallBuckle 82, minePlace 82, secondHop 82, '
          'pushUp 81, repairCrouch 78, sit 78, kickSnap 77, seizaBow 77, '
          'kickSpinBack 70, fall 69, fallWornOut 69, partyCrawl 66, '
          'jumpBigForward 64, dramaSplits 58, wallKickRight 58, '
          'shortDropBounce 56',
      'yellow clothOffFloor':
          'landHard 149, crawl 134, seizaBow 128, emoGrief 127, dogeza 103, '
          'fallKneesHands 101, fallSlipGetUp 93, fallCollapse 91, '
          'emoLoneliness 79, fallFaceFirst 72, fallBuckle 68, kneel 64',
      'yellow legThroughCloth':
          'dramaHairToss 50, emoGrief 50, landHard 46, fallTripReach 37, '
          'kneel 36, sadKneel 35, cheerFlip 33, kneelChildUp 30, '
          'kneelToChild 30, kneelChildTalk 29, longJump 29, '
          'fallSlipGetUp 28, shortKickSpin 24, boxKnees 23, kickLowFlurry 11',
    },
  },
  'low_skirt_full': {
    'female': {
      'red legThroughCloth':
          'dramaCartwheel 530, fallDiveOver 415, kickHandstand 325, '
          'kickKungFu 279, kickSnap 258, kickFront 243, ledgeClimbUp 239, '
          'swimOut 230, kickLowFlurry 210, kickHighRound 192, '
          'underCarWork 174, kickJump 173, boxKnees 167, swagArmsUp 124, '
          'fieldKnees 117, fallTripReach 103, kickPunt 98, kneelChildUp 98, '
          'kneelToChild 98, runningMan 98, shortCrossKick 98, '
          'kneelChildTalk 97, fallSlipFeetUp 91, runCrash 87, '
          'kickSpinBack 86, kickSpinHigh 84, stackGetUp 77, swagHighStep 75, '
          'kickSideDouble 70, ladderClimbTop 66, walkPunch 66, '
          'fallCollapse 65, kick 65, poseLookout 65, lie 61, '
          'poseLookoutMirror 60, rooftop 60, swimUnder 58, '
          'limitOverdrive 57, dramaSplits 56, fallBackSplash 56, '
          'fallDespair 56, stoolSit 56, wallKickRight 56, limitWildWings 55, '
          'wallKickLeft 55, fallBellySlide 54, repairCrouch 54, skyDive 54, '
          'fallFaceFirst 51',
      'yellow clothOffFloor':
          'emoGrief 272, partyCrawl 256, seizaBow 254, dogeza 240, '
          'dramaHairToss 235, crawl 208, sadKneel 207, emoLoneliness 189, '
          'kneel 187, fallSlipGetUp 174, landHard 166, fallKneesHands 156, '
          'fallBuckle 136, fallFaceFirst 119, dramaScream 95, '
          'fallDespair 93, fallCollapse 73',
      'yellow legThroughCloth':
          'wallClimb 50, dramaScream 49, riverKnees 49, swimForward 49, '
          'dead 47, oldSchoolShake 46, bedGetUp 45, sadKneel 45, '
          'bedGetIn 44, crouchWalk 44, fallSlipGetUp 44, landHard 44, '
          'fallCurlUp 43, fallWornOut 43, hatchOut 42, stoolOff 42, '
          'hatchIn 41, kneel 41, ridePush 41, ridePush_s30 41, '
          'ridePush_s34 41, ridePush_s40 41, ridePush_s60 41, '
          'ridePush_s80 41, shortKickSpin 41, energyHold 40, partyCrawl 40, '
          'riverBow 40, emoSulk 39, energyRecoil 39, dramaHairToss 38, '
          'groundPoundFall 38, groundPoundStart 38, shortKissKick 38, '
          'groundPoundLand 37, fallThrownBack 36, ladderClimb 36, '
          'longJump 36, minePlace 35, poseSitBack 35, poseSitBackMirror 35, '
          'pushUp 34, getUp 32, rideOllie_s34 32, cheerPrance 31, '
          'doubleJump 31, energyMouth 31, fallKneesHands 31, '
          'rideOllie_s60 31, rideOllie_s40 30, fallBuckle 28, walkLoose 27, '
          'cheerHeelJump 26, jumpBigForward 26, rideOllie 26, dogeza 25, '
          'energyHand 25, stomp 25, walk 24, shortSpinDrop 23, walkStomp 23, '
          'fleeRun 22, poseHemKick 21, rideOllie_s80 21, energyBlast 20, '
          'seizaBow 20, riverSpell 19, benchLaugh 18, fall 18, walkBack 18, '
          'boxDuck 17, boxPickUp 17, boxPutDown 17, maskFeet 17, '
          'shortHipsLow 17, walkCool 17, energyFire 16, partyMachine 16, '
          'revive 16, cheerWideJump 15, joyHop 15, ropeClimb 15, '
          'cheerFlip 14, land 14, rideOllie_b51 14, secondHop 13, '
          'benchIdle 12, cheerOneArm 12, crawl 12, offBalance 12, '
          'shortDropBounce 12, shortLeanStep 12, swimIdle 12, '
          'wallSlideLeft 12, alleyStrut 11, boxCover 11, cheerBigLeap 11, '
          'emoGrief 11, emoLoneliness 11, emoSly 11, ledgeJumpUpRun 11, '
          'ledgeQuickUpRun 11, lookDownEdge 11, pickUp 11, run 11, '
          'shortWideRock 11, sit 11, standUp 11',
    },
    'male': {
      'red legThroughCloth':
          'dramaCartwheel 539, fallDiveOver 512, kickHandstand 333, '
          'kickKungFu 282, swimOut 269, kickSnap 268, ledgeClimbUp 253, '
          'kickFront 248, kickLowFlurry 211, kickHighRound 209, '
          'underCarWork 196, kickJump 164, boxKnees 158, kickPunt 115, '
          'kickSideDouble 109, fieldKnees 107, kneelToChild 98, '
          'kneelChildTalk 97, kneelChildUp 97, shortCrossKick 95, '
          'swagArmsUp 94, runCrash 86, wallClimb 86, stackGetUp 85, '
          'fallTripReach 84, poseSitBackMirror 84, kickSpinBack 77, '
          'runningMan 77, ladderClimbTop 73, fallSlipFeetUp 70, '
          'fallThrownBack 69, kickSpinHigh 69, kick 68, rooftop 66, '
          'fallBackSplash 65, limitOverdrive 65, skyDive 64, bedGetIn 63, '
          'dramaScream 63, walkPunch 63, lie 61, poseLookoutMirror 61, '
          'bedGetUp 60, fallCollapse 60, poseLookout 60, fallBellySlide 58, '
          'fallWornOut 58, boxPickUp 57, boxPutDown 57, limitWildWings 57, '
          'swimUnder 57, fallDespair 56, longJump 56, shortKissKick 56, '
          'walkStomp 56, clubWave 55, dramaSplits 55, minePlace 54, '
          'clubLow 53, fallFaceFirst 53, pushUp 53, seizaBow 53, '
          'swagHighStep 53, swimForward 53',
      'yellow clothOffFloor':
          'emoGrief 299, partyCrawl 278, dramaHairToss 276, seizaBow 247, '
          'dogeza 242, crawl 241, emoLoneliness 235, kneel 215, '
          'fallKneesHands 201, landHard 190, fallSlipGetUp 186, '
          'sadKneel 172, fallBuckle 162, fallFaceFirst 130, fallDespair 92, '
          'fallCollapse 72',
      'yellow legThroughCloth':
          'hatchIn 52, hatchOut 52, ledgeJumpUpRun 51, ledgeQuickUpRun 51, '
          'walk 51, dogeza 50, oldSchoolShake 50, repairCrouch 50, '
          'emoSulk 49, energyRecoil 49, fallKneesHands 49, kneel 49, '
          'ladderClimb 49, stoolSit 49, fieldStomp 48, mixSky 48, run 48, '
          'dead 47, groundPoundLand 47, partyCrawl 47, crouchWalk 46, '
          'groundPoundStart 46, landHard 46, wallKickLeft 46, emoGrief 45, '
          'energyHold 45, fallCurlUp 45, riverKnees 45, wallKickRight 45, '
          'cheerFlip 44, doubleJump 44, energyMouth 44, getUp 44, '
          'ridePush 44, ridePush_s30 44, ridePush_s34 44, ridePush_s40 44, '
          'ridePush_s60 44, ridePush_s80 44, walkBack 44, shortKickSpin 42, '
          'crawl 41, fall 41, fallSlipGetUp 41, sit 41, boxDuck 40, '
          'groundPoundFall 40, revive 40, sadKneel 40, standUp 40, '
          'jumpBigForward 39, land 39, ledgeJumpUp 39, ledgeQuickUp 39, '
          'openChest 39, secondHop 39, shortSpinDrop 39, crouch 38, '
          'fallBuckle 38, jumpBig 38, pickUp 38, poseSitBack 38, '
          'stoolOff 38, emoLoneliness 37, benchSit 35, benchUp 35, '
          'cheerBunnyHop 35, shortDropBounce 35, sofaSlump 35, stoolIdle 35, '
          'sofaFlop 34, stoolDrink 34, energyHand 33, offBalance 33, '
          'petAnimal 31, wallSlideLeft 31, clubSpread 30, dramaHairToss 30, '
          'ko 30, riverSpell 30, stackKnockedOver 30, swimIdle 30, '
          'wallSlideRight 30, cheerBigLeap 29, jump 29, ropeClimb 29, '
          'energyBlast 28, cheerHeelJump 27, shortHipsLow 27, '
          'shortWideRock 27, sitChair 27, standFromChair 27, stomp 27, '
          'tomAndJerry 27, walkFling 27, bartTwo 26, benchLaugh 26, '
          'benchListen 26, cabbagePatch 26, emoTerror 26, riverBow 26, '
          'sleep 26, cheerWideJump 25, energyFire 25, partyStomp 25, '
          'rideOllie_s60 25, rideOllie_s80 25, tableListen 25, '
          'walkBouncy 25, walkLoose 25, cheerPrance 24, tableTalk 23, '
          'benchTalk 22, joyHop 22, ledgeGrab 22, boxShuffle 21, '
          'dramaHairBounce 21, runTurn 21, shortLeanStep 21, benchIdle 20, '
          'maskFeetB 20, maskFeet 19, alleyCombo 18, bowDeep 18, '
          'breakRock 18, cheerOneArm 18, emoExhaustion 17, emoSly 17, '
          'lookDownEdge 17, fleeRun 16, bow 15, emoLaughter 15, '
          'energyCharge 15, grenadeThrow 15, shortHipSway 15, '
          'energyChest 14, mixGroove 14, shortHipHitch 14, throwWindup 14, '
          'shortLeanBack 13, cheerFists 12, houseParty 12, knockedBack 12, '
          'ridePush_b36 12, ridePush_b42 12, ridePush_b47 12, '
          'ridePush_b51 12, shrineBow 12, saikeirei 11',
    },
  },
  'low_skirt_kilt': {
    'female': {
      'red legThroughCloth':
          'dramaCartwheel 317, kickKungFu 286, kickFront 283, kickSnap 279, '
          'fallDiveOver 277, kickSpinHigh 204, kickHandstand 177, pushUp 93, '
          'stackGetUp 89, minePlace 85, bedGetUp 84, bedGetIn 83, '
          'boxPickUp 82, boxPutDown 82, runCrash 82, kickSpinBack 81, '
          'wallKickLeft 80, wallKickRight 80, fallCurlUp 72, longJump 71, '
          'lie 70, partyCrawl 64, dogeza 63, fallThrownBack 62, '
          'fallSlipFeetUp 60, poseSitBackMirror 59, hatchOut 58, '
          'kneelChildUp 56, offBalance 54, wallClimb 53, poseSitBack 51',
      'yellow clothOffFloor':
          'crawl 222, fallKneesHands 185, landHard 182, fallBuckle 128, '
          'fallFaceFirst 125, seizaBow 124, partyCrawl 117, emoGrief 110, '
          'fallCollapse 102, dogeza 101, dramaScream 89, kneel 73, '
          'emoLoneliness 63, sadKneel 63, fallSlipGetUp 56',
      'yellow legThroughCloth':
          'jumpBigForward 49, fallSlipGetUp 48, kneelToChild 48, '
          'fallBuckle 47, dramaSplits 46, getUp 46, groundPoundStart 44, '
          'fallBellySlide 42, kneelChildTalk 41, repairCrouch 41, dead 38, '
          'landHard 38, hatchIn 36, crouchWalk 35, fallTripReach 35, '
          'groundPoundLand 34, kickLowFlurry 34, shortKickSpin 34, '
          'dramaHairToss 33, fallFaceFirst 33, fallKneesHands 33, '
          'fieldKnees 33, cheerFlip 32, fallWornOut 30, kneel 30, '
          'ladderClimbTop 30, fallDespair 28, fallCollapse 27, '
          'runningMan 26, doubleJump 25, kickJump 25, swimOut 25, '
          'seizaBow 24, shortSpinDrop 24, sadKneel 23, kickHighRound 22, '
          'emoLoneliness 21, emoGrief 20, ladderClimb 20, stoolOff 16, '
          'oldSchoolShake 15, fall 14, ledgeClimbUp 14, groundPoundFall 12, '
          'ko 12, kickPunt 11',
    },
    'male': {
      'red legThroughCloth':
          'dramaCartwheel 324, kickFront 287, kickKungFu 286, kickSnap 279, '
          'kickHandstand 215, kickSpinHigh 215, fallDiveOver 202, '
          'minePlace 95, stackGetUp 95, wallKickLeft 87, wallKickRight 86, '
          'dramaSplits 79, kickSpinBack 79, longJump 77, fallWornOut 74, '
          'runCrash 73, fallSlipGetUp 71, wallClimb 71, boxPickUp 69, '
          'boxPutDown 69, lie 67, bedGetUp 65, fallCurlUp 65, '
          'fallThrownBack 65, groundPoundStart 64, bedGetIn 63, '
          'offBalance 62, jumpBigForward 61, hatchIn 59, ladderClimbTop 56, '
          'fallSlipFeetUp 53, kickLowFlurry 53',
      'yellow clothOffFloor':
          'crawl 244, fallKneesHands 207, landHard 195, fallBuckle 168, '
          'emoGrief 150, seizaBow 146, partyCrawl 144, dogeza 133, '
          'fallFaceFirst 124, fallCollapse 102, emoLoneliness 88, '
          'fallSlipGetUp 73, kneel 65',
      'yellow legThroughCloth':
          'pushUp 52, hatchOut 51, fallTripReach 49, getUp 48, dogeza 47, '
          'fallKneesHands 47, seizaBow 47, crouchWalk 46, repairCrouch 46, '
          'emoGrief 45, landHard 44, partyCrawl 44, fallDespair 42, '
          'groundPoundLand 41, kneel 41, doubleJump 40, kneelChildTalk 40, '
          'kneelToChild 40, kneelChildUp 39, cheerFlip 38, poseSitBack 38, '
          'poseSitBackMirror 38, groundPoundFall 35, shortSpinDrop 34, '
          'dramaHairToss 32, fallBellySlide 32, emoLoneliness 31, '
          'fallFaceFirst 30, sadKneel 30, dead 28, kickJump 28, '
          'fallCollapse 27, shortKickSpin 27, ladderClimb 26, fallBuckle 25, '
          'boxKnees 23, stoolOff 23, revive 19, runningMan 19, '
          'shortDropBounce 18, fall 16, swimUnder 16',
    },
  },
  'low_skirt_ruffle_dip': {
    'female': {
      'red legThroughCloth':
          'dramaCartwheel 313, kickFront 278, kickKungFu 278, kickSnap 273, '
          'fallDiveOver 235, kickSpinHigh 229, kickHandstand 226, '
          'breakCross 171, breakPop 170, turnAround 161, turnLeft 158, '
          'turnRight 153, pepperSeedB 148, riverTwist 148, bigWave 146, '
          'jumpBig 143, walkBack 143, mixSlant 142, pepperSeed 142, '
          'riverBow 142, clubHips 141, breakRock 140, happyFeet 140, '
          'walkHeadBack 140, singSway 139, walk 139, boxWalk 138, '
          'poseHipsCrossMirror 138, dance 137, fila 137, dodgeSlide 136, '
          'elderWalk 136, emoContempt 136, emoNervousLaugh 136, '
          'gogoStep 136, shyTwist 136, skyDive 136, victoryDance 136, '
          'victoryDanceSword 136, baseballBat 135, clubLow 135, flee 135, '
          'ledgeJumpUp 135, ledgeJumpUpRun 135, ledgeQuickUp 135, '
          'ledgeQuickUpRun 135, emoAghast 133, runTurn 133, walkPocket 133, '
          'wop 133, emoAwe 132, emoSurprise 132, alleyCombo 131, '
          'riverKnees 131, riverReach 131, bartSimpson 130, chainAlley 130, '
          'clubSpread 130, riverSweep 130, standHandsBack 130, boxHook 129, '
          'cabbagePatch 129, emoUnimpressed 129, poseHandInHair 129, '
          'chainClub 128, creep 128, emoDisbelief 128, laughAlong 128, '
          'reebok 128, clubWave 127, joyHop 127, poseHemKick 127, push 127, '
          'tomAndJerry 127, emoDeadpan 126, eshaku 126, fieldStomp 126, '
          'gogoSwing 126, kick 126, mixSky 126, cough 125, getUp 125, '
          'idleScratch 125, keirei 125, lie 125, turretStand 125, '
          'brooklyn 124, eshakuFolded 124, keireiFolded 124, scratch 124, '
          'surpriseBack 124, brooklynB 123, emoHope 123, gassho 123, '
          'newSchoolShake 123, riverWave 123, run 123, beckonCome 122, '
          'poseHandsFront 122, poseHipLookAsideMirror 122, '
          'poseHoldElbowMirror 122, shimmy 122, alleyBounce 121, '
          'bartTwo 121, binocularsLook 121, bizMarkie 121, clubPoint 121, '
          'idleTwoStep 121, lookUpHuge 121, mixReach 121, '
          'poseArmsFolded 121, radioTalk 121, standRockHeels 121, '
          'twoStep 121, butterfly 120, clubHop 120, emoFrustration 120, '
          'gogoElbows 120, standHandsHips 120, walkLoose 120, '
          'alleyStrut 119, angryFists 119, bow 119, dodgeStep 119, '
          'emoCrying 119, flyGirls 119, jumpBack 119, poseStep 119, '
          'sofaFlop 119, standStretch 119, walkFling 119, bowSmall 118, '
          'chainRiver 118, emoPride 118, fallDespair 118, longJump 118, '
          'mapRead 118, partyMachine 118, standUp 118, typeStand 118, '
          'victory 118, wipeBrow 118, benchSit 117, benchUp 117, '
          'bowDeep 117, boxPutDown 117, chainBlock 117, clubCall 117, '
          'emoLonging 117, gestConfetti 117, grenadeThrow 117, '
          'handToHeart 117, idleRap 117, minePlace 117, rap 117, '
          'armWave 116, boxKnees 116, chainClubB 116, emoRelief 116, '
          'lookout 116, talkExplain 116, victoryRap 116, '
          'victoryRapSword 116, wipeGlass 116, clubCheer 115, crouch 115, '
          'dramaFinger 115, dramaHairFlick 115, emoLove 115, '
          'gestPerfect 115, gestSalute 115, gestShoulderRoll 115, '
          'gestWatching 115, hammer 115, jump 115, listenNod 115, pull 115, '
          'riverTurn 115, rogerRabbit 115, summon 115, summonShimmy 115, '
          'battleEnter 114, dramaComeHere 114, dramaHideFace 114, '
          'dramaNails 114, dramaPhone 114, dramaPresent 114, dramaWhat 114, '
          'emoDetermination 114, emoJoy 114, emoSharkRage 114, fistPump 114, '
          'fleeRun 114, gestFistChin 114, gestHipSwing 114, gestPalmTap 114, '
          'gestShyFingers 114, gestThroat 114, inspect 114, '
          'ledgeClimbUp 114, ledgeShimmyLeft 114, ledgeShimmyRight 114, '
          'openChest 114, standCrossedRock 114, swagArmChop 114, '
          'swagShades 114, swimOut 114, talkWhisper 114, bounce 113, '
          'dramaLaugh 113, emoNostalgia 113, emoShame 113, gestBeckon 113, '
          'gestSnapStick 113, gestThumbsUp 113, kneelToChild 113, '
          'limitSteelRush 113, pickUp 113, poseArmOnHead 113, runStop 113, '
          'swagFistPoint 113, swagFoldAway 113, talkArgue 113, berserk 112, '
          'cheer 112, cheerBigLeap 112, cheerFlip 112, cheerHeelJump 112, '
          'counterBeckon 112, counterHand 112, counterStand 112, '
          'emoExcitement 112, emoShock 112, fallBuckle 112, fieldWings 112, '
          'ladderClimbTop 112, lean 112, poseHemKickMirror 112, '
          'riverSpell 112, startled 112, swagCollar 112, talkCalm 112, '
          'talkExcited 112, victoryMic 112, walkCool 112, doorOpen 111, '
          'dramaHandPlay 111, emoGlower 111, fallFaceFirst 111, revive 111, '
          'riverSway 111, sit 111, stackGetUp 111, standEasy 111, '
          'stoolSit 111, doorPull 110, emoPanic 110, emoPout 110, '
          'emoWonder 110, fieldSway 110, headbang 110, heal 110, '
          'kneelChildUp 110, nodRoll 110, nodSway 110, shortKickSpin 110, '
          'shortKissKick 110, smurf 110, stackWalk 110, '
          'standArmsCrossed 110, swagArmsUp 110, sway 110, swimForward 110, '
          'walkBouncy 110, boxIdle 109, cheerFists 109, cheerFloatHop 109, '
          'dramaHips 109, idleBounce 109, listenDoubt 109, '
          'standCheckWatch 109, throwWindup 109, fieldKnees 108, '
          'kickJump 108, petAnimal 108, poseBelt 108, swagTense 108, '
          'dramaScream 107, elderIdle 107, maskFeet 107, standFromChair 107, '
          'cheerWideJump 106, cookStove 106, emoDrained 106, ko 106, '
          'ladderClimb 106, posePower 106, runCrash 106, shortWideRock 106, '
          'wallClimb 106, battleIdleHigh 105, boxJab 105, boxPickUp 105, '
          'defendMagic 105, emoBoredom 105, emoHaggard 105, hatchIn 105, '
          'mixGroove 105, oldSchoolShake 105, partyHeadHands 105, '
          'poisoned 105, poseArmOnHeadMirror 105, sweep 105, '
          'victoryClap 105, walkPunch 105, cheerWaveHop 104, '
          'emoContentment 104, emoGrubby 104, emoMischief 104, '
          'energyChest 104, energyMouth 104, kneel 104, partyCheer 104, '
          'partySharp 104, partyStageSing 104, sadKneel 104, '
          'shortLeanBack 104, sitChair 104, strafeRight 104, swagHopOut 104, '
          'swordStance 104, cheerOneArm 103, energyBlast 103, '
          'houseParty 103, limitStarfall 103, mixWings 103, shiverCold 103, '
          'shortDropBounce 103, shortElbowFrame 103, shortHipHitch 103, '
          'shortHipSway 103, special 103, stance 103, strafeLeft 103, '
          'swagHighStep 103, teeterFront 103, attack 102, castMagic 102, '
          'emoFlirtyWink 102, energyFinger 102, fallBackSplash 102, '
          'hatchOut 102, kickLowFlurry 102, lookDownEdge 102, '
          'partyStomp 102, poseHandsBehindHead 102, ridePush_b36 102, '
          'ridePush_b42 102, ridePush_b47 102, ridePush_b51 102, '
          'shortCrossKick 102, shortSpinDrop 102, stomp 102, stunned 102, '
          'teeterBack 102, useItem 102, walkStomp 102, wrenchStand 102, '
          'battleIdle 101, cheerBunnyHop 101, fallBellySlide 101, '
          'gearStance 101, hit 101, hitHeavy 101, hurt 101, kickPunt 101, '
          'knockedBack 101, limitOverdrive 101, runningMan 101, '
          'saikeirei 101, stepBack 101, stepForward 101, throwItem 101, '
          'emoPain 100, energyCharge 100, energyHand 100, energyRecoil 100, '
          'limitWildWings 100, emoRage 99, fallCollapse 99, '
          'groundPoundLand 99, partyWide 99, rideCruise_s30 99, '
          'rideCruise_s34 99, roboCop 99, crouchWalk 98, emoStrain 98, '
          'rideStand_b47 97, emoAdoration 96, energyHold 95, stoolOff 95, '
          'fallTripReach 94, fallCurlUp 93, poseWallLeanMirror 92, '
          'kickSpinBack 90, fallSlipFeetUp 89, fallThrownBack 89, '
          'poseSitBackMirror 89, crawl 88, dramaSplits 88, ridePush 87, '
          'ridePush_s30 87, ridePush_s34 87, ridePush_s40 87, '
          'ridePush_s60 87, ridePush_s80 87, offBalance 86, swimUnder 82, '
          'doubleJump 80, fallKneesHands 80, wallKickRight 80, dogeza 79, '
          'groundPoundStart 79, kickSideDouble 79, jumpBigForward 78, '
          'secondHop 78, seizaBow 77, stoolIdle 77, fall 75, '
          'kickHighRound 75, fallWornOut 73, stoolDrink 73, benchListen 72, '
          'bedGetUp 70, fallSlipGetUp 70, landHard 70, wallKickLeft 68, '
          'shrineBow 66, benchLaugh 63, partyCrawl 63, bedGetIn 62, '
          'pushUp 62, poseSitBack 61, emoGrief 60, repairCrouch 59, '
          'groundPoundFall 54, swimIdle 51',
      'yellow clothOffFloor':
          'landHard 199, emoGrief 166, seizaBow 156, dogeza 150, crawl 141, '
          'sadKneel 129, kneel 127, emoLoneliness 115, fallSlipGetUp 107, '
          'fallFaceFirst 94, fallKneesHands 83, fallCollapse 75, '
          'partyCrawl 70',
      'yellow legThroughCloth':
          'emoSulk 46, kneelChildTalk 42, stackKnockedOver 40, '
          'dramaHairToss 38, dead 34, wallSlideLeft 25, land 24, '
          'emoLoneliness 22, sofaSlump 20',
    },
    'male': {
      'red legThroughCloth':
          'dramaCartwheel 318, kickFront 281, kickKungFu 279, '
          'fallDiveOver 252, kickHandstand 244, kickSpinHigh 234, '
          'breakPop 171, skyDive 154, alleyStrut 153, fieldKnees 150, '
          'riverWave 149, breakRock 145, pepperSeedB 145, gogoStep 144, '
          'mixWings 143, runTurn 141, turnLeft 140, boxHook 139, '
          'singReach 138, riverReach 137, singSway 137, shyTwist 136, '
          'standHandsBack 136, beckonCome 135, wop 135, bartSimpson 134, '
          'clubSpread 134, creep 134, riverKnees 133, victoryDance 133, '
          'victoryDanceSword 133, turnAround 132, walkHeadBack 132, '
          'ledgeJumpUpRun 131, ledgeQuickUpRun 131, chainClub 130, '
          'emoCatCheer 130, fieldWings 130, riverTurn 130, scratch 130, '
          'bowDeep 129, boxWalk 129, elderWalk 129, poseHandInHair 129, '
          'shimmy 129, walk 129, clubWave 128, dance 128, emoConfusion 128, '
          'emoSmug 128, mixSlant 128, pepperSeed 128, standHandsHips 128, '
          'walkPocket 128, bizMarkie 127, fila 127, poseHemKick 127, '
          'binocularsLook 126, doorOpen 126, run 126, dodgeStep 125, '
          'gogoElbows 125, gogoSwing 125, riverSweep 125, cabbagePatch 124, '
          'emoDisbelief 124, newSchoolShake 124, walkBack 124, '
          'emoDeadpan 123, gassho 123, jumpBig 123, land 123, '
          'laughAlong 123, poseHipLookAsideMirror 123, '
          'poseHoldElbowMirror 123, push 123, reebok 123, turretStand 123, '
          'brooklynB 122, chainClubB 122, cheerFlip 122, clubCheer 122, '
          'jumpBigForward 122, poseHandsFront 122, standRockHeels 122, '
          'emoFrustration 121, flyGirls 121, getUp 121, lie 121, '
          'poseArmsFolded 121, radioTalk 121, rogerRabbit 121, sofaFlop 121, '
          'startled 121, walkCool 121, clubLow 120, emoCrying 120, '
          'emoHope 120, happyFeet 120, kick 120, ledgeQuickUp 120, '
          'lookUpHuge 120, poseStep 120, typeStand 120, victory 120, '
          'alleyBounce 119, bowSmall 119, breakCross 119, chainRiver 119, '
          'clubCall 119, clubHips 119, clubHop 119, cough 119, '
          'grenadeThrow 119, mapRead 119, mixReach 119, standUp 119, '
          'angryFists 118, brooklyn 118, dramaFinger 118, '
          'dramaHairFlick 118, hammer 118, handToHeart 118, keirei 118, '
          'ledgeClimbUp 118, listenNod 118, partyCheer 118, '
          'standStretch 118, talkExplain 118, throwWindup 118, '
          'wipeGlass 118, armWave 117, clubPoint 117, counterBeckon 117, '
          'counterHand 117, counterStand 117, dramaComeHere 117, '
          'emoPride 117, gestConfetti 117, jump 117, kneelToChild 117, '
          'lookout 117, riverSpell 117, runningMan 117, stackWalk 117, '
          'standEasy 117, talkWhisper 117, emoRelief 116, inspect 116, '
          'jumpBack 116, summon 116, summonShimmy 116, talkExcited 116, '
          'twoStep 116, cheerHeelJump 115, fallBuckle 115, gestBeckon 115, '
          'gestSalute 115, idleTwoStep 115, longJump 115, openChest 115, '
          'pickUp 115, revive 115, stackGetUp 115, talkCalm 115, bounce 114, '
          'butterflyB 114, dramaHideFace 114, emoDetermination 114, '
          'emoPanic 114, emoShame 114, fleeRun 114, gestPerfect 114, '
          'idleRap 114, kneelChildUp 114, ladderClimbTop 114, nodPoint 114, '
          'partyMachine 114, poseHemKickMirror 114, pull 114, rap 114, '
          'swagCollar 114, swagFistPoint 114, swagFoldAway 114, '
          'swagShades 114, talkArgue 114, tomAndJerry 114, victoryRap 114, '
          'victoryRapSword 114, walkFling 114, baseballBat 113, '
          'cheerBigLeap 113, doorPull 113, dramaHandPlay 113, dramaHips 113, '
          'dramaPresent 113, emoGlower 113, emoJoy 113, emoNostalgia 113, '
          'emoWonder 113, eshaku 113, gestWatching 113, idleScratch 113, '
          'kickJump 113, petAnimal 113, standCheckWatch 113, '
          'standCrossedRock 113, swagArmsUp 113, sway 113, walkLoose 113, '
          'berserk 112, cheerFloatHop 112, dodgeSlide 112, dramaLaugh 112, '
          'dramaNails 112, emoPout 112, emoSharkRage 112, emoShock 112, '
          'fieldSway 112, gestHipSwing 112, gestShyFingers 112, '
          'gestSnapStick 112, gestThumbsUp 112, idleBounce 112, '
          'maskFeet 112, shortKissKick 112, sit 112, swagArmChop 112, '
          'swagTense 112, chainBlock 111, cheerFists 111, cheerWideJump 111, '
          'cookStove 111, dramaPhone 111, emoExcitement 111, heal 111, '
          'ko 111, mixGroove 111, nodSway 111, riverSway 111, runCrash 111, '
          'shortHipSway 111, shortWideRock 111, standArmsCrossed 111, '
          'victoryClap 111, walkPunch 111, elderIdle 110, fieldStomp 110, '
          'flee 110, hatchIn 110, headbang 110, listenDoubt 110, mixSky 110, '
          'nodRoll 110, partyHeadHands 110, poseArmOnHeadMirror 110, '
          'riverBow 110, smurf 110, standFromChair 110, surpriseBack 110, '
          'swagHighStep 110, swagHopOut 110, teeterFront 110, '
          'battleIdle 109, boxIdle 109, cheerOneArm 109, emoContentment 109, '
          'emoFlirtyWink 109, energyBlast 109, energyFinger 109, '
          'energyMouth 109, fallBackSplash 109, gearStance 109, hit 109, '
          'kneel 109, limitOverdrive 109, limitSteelRush 109, petrified 109, '
          'poseBelt 109, shortDropBounce 109, shortElbowFrame 109, '
          'shortLeanBack 109, sitChair 109, stackStand 109, stance 109, '
          'strafeLeft 109, strafeRight 109, sweep 109, throwItem 109, '
          'attack 108, battleEnter 108, boxPickUp 108, castMagic 108, '
          'chainAlley 108, crouch 108, defendMagic 108, emoGrubby 108, '
          'emoSpirited 108, eshakuFolded 108, hitHeavy 108, houseParty 108, '
          'hurt 108, kickPunt 108, knockedBack 108, ledgeJumpUp 108, '
          'limitStarfall 108, limitWildWings 108, lookDownEdge 108, '
          'oldSchoolShake 108, partyStageSing 108, partyStomp 108, '
          'ridePush_b36 108, ridePush_b42 108, ridePush_b47 108, '
          'ridePush_b51 108, rideStand_b36 108, rideStand_s30 108, '
          'rideStand_s34 108, sadKneel 108, shiverCold 108, '
          'shortCrossKick 108, shortKickSpin 108, shortSpinDrop 108, '
          'special 108, stepBack 108, stepForward 108, swimOut 108, '
          'swordStance 108, teeterBack 108, useItem 108, wrenchStand 108, '
          'benchSit 107, benchUp 107, boxPutDown 107, cheerWaveHop 107, '
          'emoBoredom 107, emoDrained 107, emoFear 107, emoMischief 107, '
          'emoStrainPucker 107, energyChest 107, energyHand 107, '
          'fallCollapse 107, fallFaceFirst 107, hatchOut 107, poisoned 107, '
          'poseHandsBehindHead 107, poseOverShoulder 107, rideOllie_b36 107, '
          'ridePush 107, ridePush_s30 107, ridePush_s34 107, '
          'ridePush_s40 107, ridePush_s60 107, ridePush_s80 107, '
          'stunned 107, walkStomp 107, alleyCombo 106, bow 106, '
          'emoAmusement 106, emoHaggard 106, energyRecoil 106, joyHop 106, '
          'keireiFolded 106, lean 106, ledgeDrop 106, ledgeGrab 106, '
          'rideOllie_s30 106, rideStand 106, ropeClimb 106, runStop 106, '
          'shortLeanStep 106, stomp 106, stoolSit 106, victoryMic 106, '
          'castChant 105, cheerClaspHop 105, emoSuspicious 105, '
          'energyCharge 105, partySharp 105, rooftop 105, saikeirei 105, '
          'saikeireiFolded 105, shrineBow 105, stoolOff 105, walkBouncy 105, '
          'weld 105, bedGetIn 104, boxJab 104, partyWide 104, '
          'rideStand_s40 104, stackKnockedOver 104, bedGetUp 103, '
          'emoManicGrin 103, fallSlipGetUp 103, kickLowFlurry 103, '
          'stackNearMiss 103, wallClimb 103, groundPoundLand 102, '
          'kickSideDouble 102, rideOllie_s34 102, rideStand_b42 101, '
          'emoRage 100, energyFire 100, poseHipLookAside 100, '
          'poseWallLeanMirror 100, roboCop 100, shortHipHitch 100, '
          'wallKickRight 100, emoPain 99, poseHandInHairMirror 99, '
          'poseHoldElbow 99, boxKnees 98, fallKneesHands 98, emoStrain 97, '
          'fallBellySlide 97, posePowerMirror 97, crouchWalk 95, '
          'fallThrownBack 95, poseSitBackMirror 95, fallCurlUp 94, '
          'riverTwist 94, emoAdoration 93, minePlace 93, partyCrawl 93, '
          'boxDuck 92, ladderClimb 92, pushUp 92, seizaBow 92, '
          'offBalance 90, repairCrouch 89, fall 88, bartTwo 85, '
          'groundPoundStart 84, doubleJump 83, fallWornOut 83, secondHop 82, '
          'crawl 80, dramaSplits 79, dogeza 77, kickSnap 77, '
          'kickSpinBack 77, fallSlipFeetUp 74, poseSitBack 74, '
          'wallKickLeft 74, fallDespair 69, emoSulk 68, kickHighRound 60, '
          'stoolIdle 59',
      'yellow clothOffFloor':
          'landHard 199, crawl 186, emoGrief 144, fallKneesHands 144, '
          'dogeza 133, seizaBow 132, emoLoneliness 108, fallBuckle 104, '
          'kneel 99, fallFaceFirst 98, fallSlipGetUp 96, sadKneel 83, '
          'fallCollapse 75, partyCrawl 73',
      'yellow legThroughCloth':
          'emoGrief 52, swimIdle 48, swimUnder 47, stoolDrink 41, '
          'emoLoneliness 38, landHard 37, groundPoundFall 34, '
          'cheerBunnyHop 33, dramaHairToss 28, dead 27, dramaScream 22, '
          'koLying 21, kneelChildTalk 20, sofaSlump 12',
    },
  },
  'low_sock_fading': {'female': {}, 'male': {}},
  'low_sock_folk': {'female': {}, 'male': {}},
  'low_sock_party': {'female': {}, 'male': {}},
  'low_sock_party_dots': {'female': {}, 'male': {}},
  'low_sock_side_stripe': {'female': {}, 'male': {}},
  'low_sock_thigh_garden': {'female': {}, 'male': {}},
  'low_sock_tights': {'female': {}, 'male': {}},
  'low_sweat_shapes': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk': 'swimOut 37, ledgeQuickUp 33',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 50, ledgeQuickUp 49, ledgeJumpUp 41, robot 34, lie 33, '
          'ledgeJumpUpRun 28',
      'yellow hemInLeg':
          'kickHighRound 39, wallClimb 39, partyCrawl 31, limitOverdrive 28, '
          'hatchIn 27',
    },
  },
  'low_tee_splatter': {
    'female': {
      'yellow handInHand': 'poseHandsFront 28',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInLeg': 'saikeireiFolded 29',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 37, ledgeClimbUp 29, partyCrawl 29, '
          'limitOverdrive 28',
    },
  },
  'low_top_flight': {
    'female': {},
    'male': {
      'yellow armInTrunk': 'swimOut 34, ledgeQuickUp 33',
      'yellow handInHand': 'standCrossedRock 36',
    },
  },
  'low_trousers_flight': {
    'female': {},
    'male': {'yellow hemInLeg': 'kneelChildTalk 26, shortDropBounce 26'},
  },
  'low_trousers_gathered': {
    'female': {
      'yellow armInLeg': 'swimOut 34, boxPickUp 31, boxPutDown 31, pushUp 30',
      'yellow hemInLeg': 'sleep 29',
      'yellow legInLeg':
          'poseWallLean 35, poseWallLeanMirror 35, riverKnees 30, '
          'poseHipsCross 29, poseHipsCrossMirror 29, dodgeStep 28, '
          'maskFeetB 26',
    },
    'male': {
      'yellow armInLeg': 'swimOut 60, boxPutDown 29, boxPickUp 28',
      'yellow hemInLeg': 'kneelChildTalk 28',
      'yellow legInLeg':
          'sleep 42, dodgeStep 38, poseWallLean 35, poseWallLeanMirror 35, '
          'riverKnees 30, breakRock 28, poseHipsCross 27, '
          'poseHipsCrossMirror 27, maskFeetB 26',
    },
  },
  'low_trousers_leopard': {
    'female': {
      'yellow armInLeg': 'swimOut 37, boxPickUp 30, boxPutDown 30, pushUp 28',
      'yellow legInLeg':
          'breakCross 48, riverKnees 34, poseWallLean 32, '
          'poseWallLeanMirror 32, dodgeStep 30, poseHipsCross 30, '
          'poseHipsCrossMirror 30, brooklyn 27, maskFeetB 27, breakRock 26, '
          'brooklynB 26, clubWave 26, fieldKnees 26',
    },
    'male': {
      'red armInLeg': 'swimOut 62',
      'yellow armInLeg': 'boxPickUp 27, boxPutDown 27',
      'yellow hemInLeg': 'kneelChildTalk 28',
      'yellow legInLeg':
          'sleep 49, breakCross 42, poseWallLeanMirror 32, riverKnees 27, '
          'dodgeStep 26, poseWallLean 26',
    },
  },
  'low_trousers_linen': {
    'female': {
      'yellow armInLeg': 'swimOut 37, boxPickUp 30, boxPutDown 30, pushUp 28',
      'yellow legInLeg':
          'breakCross 48, riverKnees 34, poseWallLean 32, '
          'poseWallLeanMirror 32, dodgeStep 30, poseHipsCross 30, '
          'poseHipsCrossMirror 30, brooklyn 27, maskFeetB 27, breakRock 26, '
          'brooklynB 26, clubWave 26, fieldKnees 26',
    },
    'male': {
      'red armInLeg': 'swimOut 62',
      'yellow armInLeg': 'boxPickUp 27, boxPutDown 27',
      'yellow hemInLeg': 'kneelChildTalk 28',
      'yellow legInLeg':
          'sleep 49, breakCross 42, poseWallLeanMirror 32, riverKnees 27, '
          'dodgeStep 26, poseWallLean 26',
    },
  },
  'low_trousers_plaid_huge': {
    'female': {
      'yellow armInLeg': 'swimOut 34, boxPickUp 31, boxPutDown 31, pushUp 30',
      'yellow hemInLeg': 'sleep 28',
      'yellow legInLeg':
          'poseWallLean 39, poseWallLeanMirror 39, dodgeStep 33, '
          'poseHipsCross 33, poseHipsCrossMirror 33, riverKnees 32, '
          'maskFeetB 30, breakRock 27',
    },
    'male': {
      'yellow armInLeg': 'swimOut 54, boxPutDown 29, boxPickUp 28',
      'yellow hemInLeg': 'kneelChildTalk 29',
      'yellow legInLeg':
          'sleep 41, dodgeStep 32, poseWallLean 32, poseWallLeanMirror 30',
    },
  },
  'low_trousers_sweat': {
    'female': {
      'yellow armInLeg': 'swimOut 37, boxPickUp 30, boxPutDown 30, pushUp 28',
      'yellow legInLeg':
          'breakCross 48, riverKnees 34, poseWallLean 32, '
          'poseWallLeanMirror 32, dodgeStep 30, poseHipsCross 30, '
          'poseHipsCrossMirror 30, brooklyn 27, maskFeetB 27, breakRock 26, '
          'brooklynB 26, clubWave 26, fieldKnees 26',
    },
    'male': {
      'red armInLeg': 'swimOut 62',
      'yellow armInLeg': 'boxPickUp 27, boxPutDown 27',
      'yellow hemInLeg': 'kneelChildTalk 28',
      'yellow legInLeg':
          'sleep 49, breakCross 42, poseWallLeanMirror 32, riverKnees 27, '
          'dodgeStep 26, poseWallLean 26',
    },
  },
  'low_trousers_tartan': {'female': {}, 'male': {}},
  'low_vest_tailored': {
    'female': {},
    'male': {
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_waist_satchel': {
    'female': {
      'red bagInBody': 'shyTwist 74',
      'red bagInLeg':
          'skyDive 93, kickHandstand 92, dramaHairToss 75, nodSway 74, '
          'dramaCartwheel 70, clubCall 65',
      'red wornUnderFloor':
          'fallSlipGetUp 154, fallWornOut 154, lie 147, getUp 146, '
          'fallThrownBack 141, poseSitBack 140, poseSitBackMirror 140, '
          'fallBackSplash 130, runCrash 126, fallSlipFeetUp 125, revive 123, '
          'stackKnockedOver 123, ko 114, stackGetUp 114, fallDiveOver 100, '
          'koLying 70',
      'yellow bagInBody': 'clubWave 57, chainClub 38, clubSpread 35, flee 27',
      'yellow bagInLeg':
          'walkBack 60, riverSway 56, ledgeJumpUpRun 54, mixGroove 54, '
          'bartSimpson 53, ledgeQuickUpRun 53, breakRock 49, flyGirls 45, '
          'partyCrawl 39, breakCross 38, riverKnees 37, shortKissKick 37, '
          'stackGetUp 37, kickLowFlurry 36, riverReach 35, dodgeSlide 32, '
          'fallDespair 31, fieldStomp 30, mixSky 30, swimOut 30, '
          'wallClimb 30, kick 28',
      'yellow wornUnderFloor': 'underCarWork 27',
    },
    'male': {
      'red bagInLeg': 'skyDive 90, kickHandstand 81, dramaHairToss 62',
      'red wornUnderFloor':
          'getUp 140, lie 140, fallWornOut 139, fallBackSplash 132, '
          'fallSlipGetUp 132, stackKnockedOver 126, fallSlipFeetUp 123, '
          'fallThrownBack 121, ko 118, stackGetUp 118, revive 114, '
          'fallDiveOver 113, koLying 109, poseSitBack 108, '
          'poseSitBackMirror 108, runCrash 99',
      'yellow bagInBody': 'clubWave 42, shyTwist 36',
      'yellow bagInLeg':
          'dramaCartwheel 58, shortKissKick 58, clubCall 53, walkBack 53, '
          'ledgeJumpUpRun 51, ledgeQuickUpRun 51, bartSimpson 47, '
          'nodSway 47, partyCrawl 47, riverSway 47, breakRock 45, kick 44, '
          'riverKnees 44, mixGroove 43, breakCross 42, stackGetUp 41, '
          'angryFists 39, minePlace 39, dodgeSlide 36, riverReach 35, '
          'walkCool 35, fallDespair 33, fieldStomp 33, mixSky 33, '
          'wallClimb 33, clubLow 30, bartTwo 29, chainBlock 28, '
          'chainClubB 28, walkPunch 28, chainAlley 27, walk 27, flyGirls 26, '
          'kickLowFlurry 26',
      'yellow wornUnderFloor': 'underCarWork 29',
    },
  },
  'low_wrist_fishnet': {'female': {}, 'male': {}},
  'low_wrist_wrap': {'female': {}, 'male': {}},
  'skirt_long_flowy': {
    'anime': {
      'red legThroughCloth':
          'kickFront 166, kickKungFu 156, fallThrownBack 147, '
          'doubleJump 142, groundPoundStart 142, kickSnap 142, swimOut 130, '
          'ledgeClimbUp 127, runCrash 123, bedGetIn 115, bedGetUp 115, '
          'kickLowFlurry 105, sadKneel 87, emoGrief 75, shortDropBounce 59, '
          'dogeza 58, dramaHairToss 58, fallKneesHands 58, seizaBow 58, '
          'emoLoneliness 57, partyCrawl 56, minePlace 49, fallBuckle 48',
      'yellow clothOffFloor':
          'dramaSplits 147, landHard 145, fallBuckle 85, partyCrawl 72, '
          'seizaBow 71, sadKneel 64, fallKneesHands 63, kneel 58, emoGrief 54',
      'yellow legThroughCloth':
          'kneel 52, landHard 52, emoSulk 51, boxPickUp 48, boxPutDown 48, '
          'fallWornOut 46, kickHandstand 45, fallCurlUp 39, sit 37, '
          'standUp 37, shortSpinDrop 32, benchSit 31, benchUp 31, '
          'dramaSplits 30, repairCrouch 29, boxDuck 28, crawl 28, '
          'groundPoundLand 27, kneelChildTalk 18, petAnimal 18, '
          'shortWideRock 18, revive 17, cheerWideJump 16, kneelChildUp 16, '
          'kneelToChild 16, offBalance 16, benchListen 15, dramaScream 15, '
          'sofaFlop 15, groundPoundFall 14, pushUp 14, stoolSit 14, '
          'fallSlipGetUp 13, runTurn 13, secondHop 13, stoolDrink 13, '
          'stoolIdle 13, stoolOff 13, tableListen 13, wallKickLeft 13, '
          'wallKickRight 13, benchLaugh 12, cheerBunnyHop 12, fall 12, '
          'fleeRun 12, jumpBig 12, ladderClimb 12, stackGetUp 12, '
          'longJump 11, ropeClimb 11, tableTalk 11',
    },
  },
};
