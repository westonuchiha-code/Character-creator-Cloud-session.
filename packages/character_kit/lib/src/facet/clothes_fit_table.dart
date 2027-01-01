// Written by the Character Creator's tool/garment_fit_test.dart
// (PART=table). Do not edit by hand.
//
// By garment and body (`female`, `male`, `anime`): what goes wrong
// (`<level> <code>`) in which moves, by how many millimetres, the worst
// first. A garment listed with nothing suits every move.
const clothesFitTable = <String, Map<String, Map<String, String>>>{
  'low_bag_chain': {
    'female': {
      'red bagInLeg': 'skyDive 66, kickHandstand 62',
      'red wornUnderFloor':
          'fallWornOut 115, fallSlipGetUp 110, lie 109, getUp 105, '
          'fallBackSplash 98, fallThrownBack 95, stackKnockedOver 95, '
          'poseSitBack 93, poseSitBackMirror 93, fallSlipFeetUp 90, ko 86, '
          'stackGetUp 86, revive 83, runCrash 79, fallDiveOver 74',
      'yellow bagInBody': 'shyTwist 33',
      'yellow bagInLeg':
          'dramaCartwheel 51, breakCross 47, shortKissKick 43, breakRock 41, '
          'chainAlley 39, clubCall 38, dodgeSlide 36, butterfly 35, '
          'nodSway 35, riverSway 35, dramaHairToss 33, riverKnees 33, '
          'stackGetUp 33, riverTwist 32, bartSimpson 29, chainClub 29, '
          'ledgeJumpUpRun 29, ledgeQuickUpRun 28, ledgeJumpUp 26, '
          'ledgeQuickUp 26',
      'yellow wornUnderFloor': 'koLying 45',
    },
    'male': {
      'red wornUnderFloor':
          'getUp 103, lie 102, fallWornOut 99, fallBackSplash 98, '
          'stackKnockedOver 96, fallSlipFeetUp 93, fallThrownBack 93, ko 89, '
          'stackGetUp 89, fallDiveOver 87, fallSlipGetUp 87, revive 86, '
          'koLying 83',
      'yellow bagInLeg':
          'skyDive 54, kickHandstand 51, minePlace 40, stackGetUp 40, '
          'dramaCartwheel 35, nodSway 28, riverSway 28, clubCall 26',
      'yellow wornUnderFloor':
          'poseSitBack 60, poseSitBackMirror 60, runCrash 51',
    },
  },
  'low_bag_clear': {
    'female': {
      'red bagInBody':
          'energyHand 96, hitHeavy 81, standHandsBack 76, energyBlast 71, '
          'knockedBack 64, hit 63',
      'red bagInLeg': 'stackGetUp 119, kickLowFlurry 98, swimOut 87',
      'red wornUnderFloor':
          'fallDiveOver 140, fallThrownBack 135, lie 125, revive 115, '
          'stackKnockedOver 114, stackGetUp 107, getUp 97, ko 96, '
          'fallSlipFeetUp 93, fallBackSplash 85, koLying 73',
      'yellow bagInBody':
          'hurt 57, shortLeanBack 55, clubWave 51, runStop 47, lean 43, '
          'cheerHeelJump 41, summon 41, summonShimmy 41, skyDive 40, '
          'dramaScream 39, stackWalk 39, rooftop 34, shortKissKick 33, '
          'energyMouth 32, jumpBack 32, special 32, startled 32, victory 32, '
          'standStretch 31, doorPull 30, ko 30, benchLaugh 29, '
          'emoStartled 28, energyRecoil 28, walkHeadBack 28, clubLow 27, '
          'sadKneel 27, cheerBigLeap 26, teeterFront 26',
      'yellow bagInLeg':
          'kickFront 50, pushUp 46, minePlace 33, kickHandstand 26',
      'yellow wornUnderFloor': 'underCarWork 48, fallWornOut 45',
    },
    'male': {
      'red bagInBody': 'energyHand 96, energyBlast 75',
      'red bagInLeg': 'stackGetUp 118, kickLowFlurry 98, swimOut 82',
      'red wornUnderFloor':
          'fallThrownBack 170, lie 162, fallDiveOver 160, getUp 145, '
          'revive 145, stackKnockedOver 145, koLying 143, ko 141, '
          'fallBackSplash 139, fallWornOut 135, stackGetUp 133, '
          'fallSlipFeetUp 123, underCarWork 79',
      'yellow bagInBody':
          'standHandsBack 51, hitHeavy 50, doorPull 45, fidget 39, '
          'fieldKnees 39, energyFinger 31, clubWave 26',
      'yellow bagInLeg': 'kickFront 48, minePlace 34, pushUp 27',
    },
  },
  'low_bag_clutch': {
    'female': {
      'red bagInLeg':
          'sofaFlop 81, benchUp 69, benchSit 68, handToHeart 68, '
          'laughAlong 68, radioTalk 68, lookDownEdge 67, saikeireiFolded 67, '
          'standScratchHead 67, minePlace 66, phoneTalk 66, standStretch 66, '
          'throwWindup 66, lookout 65, maskFeet 65, poseStep 64, '
          'boxPutDown 61',
      'red wornUnderFloor':
          'dead 74, ko 73, koLying 71, getUp 70, lie 69, revive 68, '
          'stackGetUp 66, runCrash 63',
      'yellow bagInLeg':
          'phoneHangUpLeft 60, boxPickUp 58, phonePickUpLeft 58, fleeRun 56, '
          'talkExplain 55, surpriseBack 54, emoNostalgia 53, '
          'eshakuFolded 53, point 53, dramaFinger 52, lookUpHuge 52, '
          'bowDeep 51, dramaPresent 51, beckonCome 50, posePower 50, '
          'headbang 49, cough 48, kneelChildUp 47, kneelToChild 47, '
          'petAnimal 47, poseLeanThigh 44, wipeBrow 44, emoGuilt 43, '
          'shortHipsLow 43, emoDeadpan 42, keireiFolded 41, '
          'emoExhaustion 40, gassho 39, poseLookoutMirror 39, '
          'emoEmbarrassment 38, eshaku 38, lookAround 37, phoneHangUp 36, '
          'standCheckWatch 36, talkWhisper 36, flee 35, shyTwist 35, '
          'fieldKnees 34, pepperSeedB 34, talkCalm 34, phonePickUp 33, '
          'pointWay 33, seizaBow 31, shortElbowFrame 31, shortLeanStep 29, '
          'kneelChildTalk 28, saikeirei 28, benchLaugh 26, chainRiver 26, '
          'keirei 26',
      'yellow wornUnderFloor':
          'fallTripReach 57, crawl 56, fallBackSplash 56, fallThrownBack 56, '
          'partyCrawl 45, fallDespair 41, kickHandstand 39, fallCurlUp 38, '
          'fallDiveOver 34, dramaScream 30, dramaSplits 30, '
          'fallBellySlide 29, fallSlipGetUp 26, landHard 26',
    },
    'male': {
      'red bagInLeg': 'sofaFlop 75, benchUp 65, minePlace 64',
      'red wornUnderFloor': 'ko 66, revive 62, stackGetUp 62',
      'yellow bagInLeg':
          'saikeireiFolded 58, benchSit 44, shyTwist 41, seizaBow 38, '
          'kneelChildUp 37, kneelToChild 37, poseLeanThigh 35, '
          'shortHipsLow 34, emoBlankStare 33, emoExhaustion 32, '
          'posePower 30, keireiFolded 28, kneelChildTalk 28, dogeza 27, '
          'dramaPresent 27, standEasy 27, emoLoneliness 26, point 26',
      'yellow wornUnderFloor':
          'koLying 60, getUp 57, lie 57, runCrash 56, crawl 54, dead 54, '
          'fallTripReach 52, fallBackSplash 42, fallThrownBack 42, '
          'partyCrawl 36, fallDespair 32, fallCurlUp 30, kickHandstand 30, '
          'fallDiveOver 27',
    },
  },
  'low_bag_cord': {
    'female': {
      'red bagInBody':
          'energyHand 99, standHandsBack 96, hitHeavy 77, hit 75, '
          'energyBlast 74, knockedBack 74, hurt 70, clubWave 66, '
          'shortLeanBack 66',
      'red bagInLeg': 'stackGetUp 119, kickLowFlurry 99, swimOut 87',
      'red wornUnderFloor':
          'fallDiveOver 173, fallThrownBack 165, lie 157, revive 144, '
          'stackKnockedOver 142, stackGetUp 135, getUp 130, ko 128, '
          'fallSlipFeetUp 126, fallBackSplash 115, koLying 107, '
          'underCarWork 79, fallWornOut 73',
      'yellow bagInBody':
          'runStop 59, cheerHeelJump 56, lean 56, summon 55, '
          'summonShimmy 55, skyDive 53, stackWalk 53, dramaScream 52, '
          'energyMouth 50, standStretch 47, emoStartled 46, special 46, '
          'victory 46, ko 45, rooftop 45, benchLaugh 44, energyRecoil 44, '
          'sadKneel 43, stackStand 42, jumpBack 41, startled 41, '
          'emoSmugGlow 40, walkHeadBack 40, castMagic 39, emoShocked 39, '
          'mixSlant 39, pepperSeed 39, clubLow 38, dramaLaugh 38, '
          'petrified 38, stunned 38, emoTriumph 37, surpriseBack 37, '
          'riverWave 36, swimUnder 36, posePowerMirror 34, emoPride 33, '
          'fallDespair 33, fieldSway 33, limitStarfall 33, posePower 32, '
          'useItem 32, doorPull 31, shortKissKick 31, grenadeThrow 30, '
          'riverSpell 30, shortWideRock 30, throwWindup 30, creep 29, '
          'poseBelt 29, emoBawling 28, emoSurprise 28, teeterFront 28, '
          'emoHope 27, emoWonder 27, idleLong 27, lookUpHuge 27, '
          'riverKnees 27, fidget 26',
      'yellow bagInLeg': 'kickFront 49, pushUp 45, minePlace 34',
    },
    'male': {
      'red bagInBody':
          'energyHand 103, energyBlast 94, hitHeavy 69, standHandsBack 64',
      'red bagInLeg': 'stackGetUp 113, kickLowFlurry 92, swimOut 76',
      'red wornUnderFloor':
          'fallThrownBack 191, lie 183, fallDiveOver 182, getUp 168, '
          'revive 168, stackKnockedOver 167, koLying 166, ko 164, '
          'fallBackSplash 161, fallWornOut 158, stackGetUp 151, '
          'fallSlipFeetUp 144, underCarWork 100',
      'yellow bagInBody':
          'clubWave 47, doorPull 43, fidget 40, hit 39, knockedBack 39, '
          'fieldKnees 37, energyFinger 32, hurt 32, shortLeanBack 27, '
          'receiveItem 26',
      'yellow bagInLeg': 'kickFront 43, minePlace 32, pushUp 28',
    },
  },
  'low_bag_fringed': {
    'female': {
      'red bagInBody': 'shyTwist 69, fieldSway 61',
      'red bagInLeg':
          'dramaHairToss 121, skyDive 110, kickHandstand 107, '
          'dramaCartwheel 88, breakCross 84, nodSway 82, riverSway 82, '
          'shortKissKick 75, clubCall 74, walk 65, riverKnees 64, '
          'riverTwist 63, fallDespair 62, kick 62, fieldKnees 61',
      'red wornUnderFloor':
          'poseSitBack 270, poseSitBackMirror 270, getUp 269, lie 269, '
          'runCrash 266, fallThrownBack 255, revive 253, fallSlipGetUp 244, '
          'fallWornOut 212, stackGetUp 197, fallSlipFeetUp 173, '
          'dramaSplits 165, fallBackSplash 153, stackKnockedOver 132, '
          'ko 120, fallDiveOver 105, kneel 92, seizaBow 73, dogeza 70, '
          'koLying 66',
      'yellow bagInBody':
          'clubWave 44, flee 34, emoSleepiness 32, phoneHangUp 32, '
          'phonePickUp 29, chainClub 27',
      'yellow bagInLeg':
          'chainClub 60, bartSimpson 59, riverReach 54, fieldStomp 52, '
          'mixSky 52, joyHop 48, walkBack 48, partyCrawl 45, tomAndJerry 41, '
          'angryFists 40, shortWideRock 40, breakRock 37, dramaScream 37, '
          'flyGirls 37, shortHipsLow 35, singReach 35, stackGetUp 34, '
          'wallClimb 29, minePlace 27, standCrossedRock 27',
      'yellow wornUnderFloor': 'sadKneel 53, emoLoneliness 33, partyCrawl 33',
    },
    'male': {
      'red bagInLeg':
          'skyDive 127, kneel 114, walkPunch 109, dramaHairToss 108, '
          'kickHandstand 106, walk 103, walkBack 102, nodSway 89, '
          'riverSway 89, breakCross 88, kick 86, dramaCartwheel 82, '
          'clubCall 77, fallDespair 77, breakRock 66, riverKnees 66, '
          'fieldKnees 64, fieldStomp 64, mixSky 64, sadKneel 64, '
          'shortKissKick 64, clubLow 61',
      'red wornUnderFloor':
          'getUp 237, lie 237, poseSitBack 237, poseSitBackMirror 237, '
          'runCrash 235, fallThrownBack 234, revive 232, fallSlipGetUp 223, '
          'fallWornOut 198, stackGetUp 167, fallBackSplash 155, '
          'fallSlipFeetUp 153, dramaSplits 147, stackKnockedOver 135, '
          'ko 125, fallDiveOver 111, koLying 105',
      'yellow bagInBody':
          'emoBlankStare 55, shyTwist 54, emoRelief 45, clubWave 39, '
          'standEasy 29',
      'yellow bagInLeg':
          'angryFists 57, kickFront 56, walkHeadBack 55, alleyCombo 54, '
          'dodgeSlide 54, riverReach 53, bartSimpson 52, chainClub 50, '
          'riverTwist 45, tomAndJerry 45, joyHop 43, mixGroove 43, '
          'singReach 42, partyCrawl 40, stackGetUp 40, chainAlley 39, '
          'cheerFlip 39, minePlace 39, dramaScream 38, wallClimb 38, '
          'flyGirls 37, bartTwo 36, shortWideRock 33, standCrossedRock 33, '
          'chainBlock 29, chainClubB 29, riverBow 28',
      'yellow wornUnderFloor': 'seizaBow 47, dogeza 45, kneel 45, sadKneel 33',
    },
  },
  'low_bag_hiking': {
    'female': {
      'red bagInBody':
          'energyHand 133, energyBlast 120, standHandsBack 120, '
          'clubWave 109, skyDive 67, summonShimmy 67, cheerHeelJump 66, '
          'shortLeanBack 66, summon 66',
      'red bagInLeg': 'stackGetUp 120, kickLowFlurry 100, swimOut 86',
      'red wornUnderFloor':
          'fallDiveOver 231, fallThrownBack 229, lie 218, revive 210, '
          'stackKnockedOver 208, stackGetUp 201, ko 189, getUp 188, '
          'fallSlipFeetUp 186, fallBackSplash 179, koLying 163, '
          'underCarWork 140, fallWornOut 137',
      'yellow bagInBody':
          'knockedBack 60, energyMouth 59, dramaScream 56, runStop 56, '
          'clubHop 54, lean 54, hurt 53, hit 52, sadKneel 50, victory 49, '
          'hitHeavy 47, special 46, stackWalk 46, poseHipsBack 42, '
          'poseHipsBackMirror 42, standStretch 42, emoSmugGlow 38, '
          'castMagic 37, emoStartled 37, ko 37, emoShocked 35, '
          'energyRecoil 35, rooftop 34, doorPull 33, jumpBack 33, '
          'startled 33, dramaLaugh 31, stackStand 31, fallDespair 30, '
          'shyTwist 30, useItem 30, fidget 29, clubLow 28, benchLaugh 27, '
          'fieldKnees 26',
      'yellow bagInLeg':
          'kickFront 48, pushUp 46, dramaSplits 40, minePlace 35',
      'yellow wornUnderFloor':
          'fallSlipGetUp 51, poseSitBack 30, poseSitBackMirror 30',
    },
    'male': {
      'red bagInBody':
          'energyHand 122, energyBlast 102, standHandsBack 90, hitHeavy 80, '
          'clubWave 77',
      'red bagInLeg': 'stackGetUp 113, kickLowFlurry 91, swimOut 75',
      'red wornUnderFloor':
          'fallThrownBack 237, lie 228, fallDiveOver 226, revive 213, '
          'getUp 211, stackKnockedOver 210, koLying 207, ko 206, '
          'fallBackSplash 204, stackGetUp 202, fallWornOut 200, '
          'fallSlipFeetUp 190, underCarWork 145',
      'yellow bagInBody':
          'hit 58, knockedBack 54, hurt 48, shortLeanBack 43, '
          'poseHipsBack 38, doorPull 37, poseHipsBackMirror 37, fidget 35, '
          'fieldKnees 35, summonShimmy 35, summon 34, cheerHeelJump 33, '
          'dramaScream 32, skyDive 32, energyMouth 30, energyFinger 28, '
          'runStop 28',
      'yellow bagInLeg': 'kickFront 43, minePlace 32, pushUp 27',
    },
  },
  'low_bag_holdall': {
    'female': {
      'red bagInBody':
          'grenadeThrow 172, shyTwist 172, throwWindup 160, clubWave 159, '
          'clubHop 145, walk 144, nodPoint 142, flee 138, chainClub 136, '
          'walkStomp 134, walkPocket 133, clubSpread 131, shortKneeTurn 131, '
          'walkLoose 127, clubHips 124, walkBack 121, sadKneel 120, '
          'riverBow 119, sad 119, fleeRun 118, bedGetIn 116, bedGetUp 116, '
          'run 113, phoneHangUp 111, phonePickUp 111, fieldSway 105, '
          'crouchWalk 102, emoSleepiness 101, sofaFlop 99, emoRelief 98, '
          'bizMarkie 94, kick 91, shortKissKick 91, hatchOut 88, '
          'emoBlankStare 85, emoNervousSmile 84, hatchIn 84, '
          'emoCuriosity 75, cough 74, walkPunch 73, pepperSeed 72, '
          'bedSleep 70, standUp 69, sit 68, fidget 66, runningMan 66, '
          'emoDrained 63, idleTwoStep 63, lookAround 63, twoStep 63, '
          'pepperSeedB 61',
      'red bagInLeg':
          'sadKneel 144, skyDive 141, dramaCartwheel 132, partyCrawl 124, '
          'kickHandstand 123, dramaHairToss 119, wallClimb 111, nodSway 96, '
          'riverSway 96, bartSimpson 92, shortKissKick 85, riverBow 68, '
          'dramaSplits 66, kickHighRound 64, reebok 62',
      'red wornUnderFloor':
          'fallWornOut 306, fallSlipGetUp 299, lie 299, getUp 293, '
          'fallBackSplash 281, fallSlipFeetUp 277, fallThrownBack 273, '
          'stackKnockedOver 272, ko 262, stackGetUp 262, revive 256, '
          'poseSitBack 252, poseSitBackMirror 252, fallDiveOver 245, '
          'runCrash 219, koLying 214, underCarWork 171, dramaSplits 82',
      'yellow bagInBody':
          'laughAlong 59, riverReach 58, nodRoll 57, headbang 56, '
          'riverSpell 56, emoPout 55, boxPutDown 52, doorOpen 52, kneel 52, '
          'lookout 51, emoGrubby 50, pointWay 49, standEasy 49, wipeBrow 49, '
          'emoGuilt 47, petAnimal 47, boxPickUp 46, elderWalk 46, '
          'jumpBigForward 45, jump 44, kneelToChild 44, crouch 42, '
          'kneelChildUp 42, emoDeadpan 41, pickUp 41, doorPull 40, '
          'emoEmbarrassment 40, emoTease 40, riverTwist 40, '
          'poseHandInHair 38, talkWhisper 38, riverKnees 35, handToHeart 34, '
          'chainRiver 33, aizuchi 32, walkFling 32, shrug 30, bowDeep 29, '
          'point 29, talkArgue 29, bowSmall 28, eshaku 28, keirei 28, '
          'ridePush_b36 28, ridePush_b42 28, ridePush_b47 28, '
          'ridePush_b51 28, saikeirei 28, bow 27, getUp 27, nod 27, '
          'nodSmall 27, poseOverShoulderMirror 27, shake 27, '
          'standHandsBack 27, phoneListen 26, shortCrossKick 26',
      'yellow bagInLeg':
          'shortHipsLow 55, kickSideDouble 53, clubLow 50, stackGetUp 44, '
          'breakCross 42, minePlace 41, shortHipHitch 40, bizMarkie 37, '
          'fieldKnees 37, fieldSway 37, hitHeavy 37, kickFront 37, '
          'kickKungFu 37, rideOllie_b51 37, shortWideRock 37, '
          'standCrossedRock 36, walkStomp 36, kickLowFlurry 33, '
          'rideOllie_s30 33, rideOllie_b47 32, rideOllie_b42 29, '
          'rideOllie_s60 29, rideOllie_s80 29, rideOllie 28, '
          'rideOllie_b36 28, rideOllie_s40 28, rideOllie_s34 27, special 26, '
          'swimOut 26',
    },
    'male': {
      'red bagInBody':
          'clubWave 174, shyTwist 171, nodPoint 158, fleeRun 142, '
          'emoRelief 137, flee 137, clubHop 130, throwWindup 127, '
          'emoSleepiness 124, riverBow 124, walk 122, bedGetIn 120, '
          'hatchOut 115, bedGetUp 114, shortKneeTurn 113, run 112, '
          'emoBlankStare 111, sad 111, walkBack 111, clubHips 109, '
          'bizMarkie 108, clubSpread 104, hatchIn 102, phoneHangUp 101, '
          'phonePickUp 101, walkLoose 101, chainClub 96, fieldSway 96, '
          'sadKneel 92, sofaFlop 89, standEasy 87, nodRoll 81, '
          'crouchWalk 80, kick 79, walkPocket 75, emoNervousSmile 74, '
          'shortWideRock 74, walkStomp 69, pointWay 67, wipeBrow 67, '
          'walkPunch 65, pepperSeed 64, cough 63, grenadeThrow 63, '
          'poseHandInHair 62, emoDrained 61',
      'red bagInLeg':
          'dramaHairToss 144, skyDive 139, partyCrawl 134, '
          'dramaCartwheel 127, kickHandstand 115, wallClimb 115, '
          'shortKissKick 101, bartSimpson 96, nodSway 88, riverSway 88, '
          'riverBow 84, dramaSplits 77, kickHighRound 73, sadKneel 73, '
          'kickSideDouble 66, ledgeJumpUpRun 64, shortHipsLow 63',
      'red wornUnderFloor':
          'lie 293, getUp 292, fallWornOut 291, fallBackSplash 282, '
          'fallSlipGetUp 277, stackKnockedOver 274, fallSlipFeetUp 271, '
          'ko 265, stackGetUp 265, fallThrownBack 263, revive 260, '
          'fallDiveOver 258, koLying 253, poseSitBack 219, '
          'poseSitBackMirror 219, runCrash 199, underCarWork 173, '
          'dramaSplits 64',
      'yellow bagInBody':
          'bedSleep 60, emoEmbarrassment 57, emoGuilt 57, idleTwoStep 57, '
          'twoStep 57, emoCuriosity 56, lookout 55, doorOpen 54, sit 54, '
          'standUp 54, laughAlong 53, lookAround 53, fidget 49, '
          'shortKissKick 48, headbang 47, pepperSeedB 46, boxPutDown 44, '
          'doorPull 43, kneel 42, riverReach 42, emoDeadpan 41, '
          'emoGrubby 40, petAnimal 39, phoneListen 39, standScratchHead 39, '
          'boxPickUp 35, poseOverShoulderMirror 35, elderWalk 34, '
          'chainRiver 33, jump 33, kneelToChild 33, crouch 32, '
          'kneelChildUp 32, runningMan 32, jumpBigForward 31, pickUp 31, '
          'riverSpell 31, riverTwist 31, riverTurn 27, point 26',
      'yellow bagInLeg':
          'shortWideRock 60, minePlace 56, standCrossedRock 54, '
          'mixGroove 52, fieldKnees 47, stackGetUp 47, clubLow 41, '
          'bizMarkie 39, angryFists 38, clubCall 38, fieldSway 38, '
          'ledgeQuickUpRun 38, walkCool 37, breakCross 34, ledgeJumpUp 32, '
          'ledgeQuickUp 32, flyGirls 31, boxPickUp 26, boxPutDown 26, '
          'dodgeSlide 26, houseParty 26, kick 26, kneel 26, swimUnder 26, '
          'walkBack 26',
    },
  },
  'low_bag_mini': {
    'female': {
      'red bagInLeg': 'stackGetUp 101, kickLowFlurry 75, swimOut 64',
      'red wornUnderFloor': 'fallDiveOver 88, fallThrownBack 74, lie 71',
      'yellow bagInBody': 'energyHand 55, energyBlast 47',
      'yellow bagInLeg': 'pushUp 32',
      'yellow wornUnderFloor':
          'revive 49, getUp 47, stackKnockedOver 46, ko 41, stackGetUp 40, '
          'fallSlipFeetUp 39, koLying 26',
    },
    'male': {
      'red bagInBody': 'energyHand 77, energyBlast 64',
      'red bagInLeg': 'stackGetUp 116, kickLowFlurry 91, swimOut 77',
      'red wornUnderFloor':
          'fallThrownBack 120, fallDiveOver 114, lie 113, koLying 102, '
          'getUp 101, revive 101, ko 100, stackKnockedOver 99, '
          'fallBackSplash 96, fallWornOut 93, fallSlipFeetUp 73, '
          'stackGetUp 72',
      'yellow bagInBody':
          'doorPull 44, fidget 39, fieldKnees 39, energyFinger 34, '
          'receiveItem 30',
      'yellow bagInLeg': 'pushUp 32, kickFront 31',
      'yellow wornUnderFloor': 'underCarWork 27',
    },
  },
  'low_bag_mini_plaid': {
    'female': {
      'red bagInLeg': 'stackGetUp 101, kickLowFlurry 75, swimOut 64',
      'red wornUnderFloor': 'fallDiveOver 88, fallThrownBack 74, lie 71',
      'yellow bagInBody': 'energyHand 55, energyBlast 47',
      'yellow bagInLeg': 'pushUp 32',
      'yellow wornUnderFloor':
          'revive 49, getUp 47, stackKnockedOver 46, ko 41, stackGetUp 40, '
          'fallSlipFeetUp 39, koLying 26',
    },
    'male': {
      'red bagInBody': 'energyHand 77, energyBlast 64',
      'red bagInLeg': 'stackGetUp 116, kickLowFlurry 91, swimOut 77',
      'red wornUnderFloor':
          'fallThrownBack 120, fallDiveOver 114, lie 113, koLying 102, '
          'getUp 101, revive 101, ko 100, stackKnockedOver 99, '
          'fallBackSplash 96, fallWornOut 93, fallSlipFeetUp 73, '
          'stackGetUp 72',
      'yellow bagInBody':
          'doorPull 44, fidget 39, fieldKnees 39, energyFinger 34, '
          'receiveItem 30',
      'yellow bagInLeg': 'pushUp 32, kickFront 31',
      'yellow wornUnderFloor': 'underCarWork 27',
    },
  },
  'low_bag_rucksack': {
    'female': {
      'red bagInBody':
          'standHandsBack 111, energyHand 108, clubWave 99, energyBlast 93, '
          'shortLeanBack 73, knockedBack 72, runStop 68, hurt 67, hit 66, '
          'skyDive 62, cheerHeelJump 61',
      'red bagInLeg': 'stackGetUp 122, kickLowFlurry 99, swimOut 86',
      'red wornUnderFloor':
          'fallDiveOver 203, fallThrownBack 201, lie 189, revive 182, '
          'stackKnockedOver 181, stackGetUp 173, ko 160, getUp 159, '
          'fallSlipFeetUp 157, fallBackSplash 151, koLying 134, '
          'underCarWork 114, fallWornOut 112',
      'yellow bagInBody':
          'summon 60, summonShimmy 60, dramaScream 58, hitHeavy 58, '
          'energyMouth 56, lean 54, victory 54, special 51, stackWalk 50, '
          'sadKneel 49, standStretch 47, castMagic 45, emoSmugGlow 42, '
          'emoStartled 42, ko 42, emoShocked 41, jumpBack 39, rooftop 39, '
          'startled 39, energyRecoil 37, dramaLaugh 35, stackStand 34, '
          'doorPull 33, benchLaugh 32, useItem 32, mixSlant 29, '
          'pepperSeed 29, petrified 27, stunned 27',
      'yellow bagInLeg':
          'kickFront 48, pushUp 45, dramaSplits 30, minePlace 30',
      'yellow wornUnderFloor': 'fallSlipGetUp 32',
    },
    'male': {
      'red bagInBody':
          'energyHand 113, energyBlast 91, standHandsBack 82, hitHeavy 80, '
          'clubWave 73',
      'red bagInLeg': 'stackGetUp 116, kickLowFlurry 95, swimOut 79',
      'red wornUnderFloor':
          'fallThrownBack 212, lie 204, fallDiveOver 202, revive 189, '
          'getUp 186, stackKnockedOver 186, koLying 183, ko 181, '
          'fallBackSplash 179, stackGetUp 178, fallWornOut 175, '
          'fallSlipFeetUp 165, underCarWork 124',
      'yellow bagInBody':
          'hit 53, knockedBack 51, doorPull 46, hurt 42, shortLeanBack 42, '
          'fidget 41, fieldKnees 40, runStop 31, energyFinger 29, '
          'receiveItem 29, skyDive 29, summonShimmy 29, dramaScream 28, '
          'summon 27',
      'yellow bagInLeg': 'kickFront 44, minePlace 33, pushUp 27',
    },
  },
  'low_bag_school': {
    'female': {
      'red bagInBody': 'energyBlast 72, energyHand 72',
      'red bagInLeg': 'stackGetUp 115, kickLowFlurry 90, swimOut 77',
      'red wornUnderFloor':
          'fallDiveOver 128, fallThrownBack 118, lie 113, revive 97, '
          'stackKnockedOver 95, stackGetUp 88, getUp 86, ko 83, '
          'fallSlipFeetUp 81, fallBackSplash 68, koLying 63',
      'yellow bagInBody': 'hitHeavy 48, standHandsBack 41, clubWave 28',
      'yellow bagInLeg': 'pushUp 38, kickFront 36',
      'yellow wornUnderFloor': 'underCarWork 34, fallWornOut 30',
    },
    'male': {
      'red bagInBody': 'energyHand 107, energyBlast 86',
      'red bagInLeg': 'stackGetUp 113, kickLowFlurry 91, swimOut 76',
      'red wornUnderFloor':
          'fallThrownBack 161, lie 154, fallDiveOver 153, getUp 139, '
          'revive 139, koLying 138, stackKnockedOver 138, ko 137, '
          'fallBackSplash 133, fallWornOut 130, stackGetUp 119, '
          'fallSlipFeetUp 114, underCarWork 69',
      'yellow bagInBody':
          'doorPull 45, fidget 39, fieldKnees 39, energyFinger 31, '
          'receiveItem 28',
      'yellow bagInLeg': 'kickFront 37, pushUp 27',
    },
  },
  'low_belt_big_buckle': {'female': {}, 'male': {}},
  'low_belt_butterfly': {'female': {}, 'male': {}},
  'low_belt_duty': {'female': {}, 'male': {}},
  'low_belt_pouches_chains': {'female': {}, 'male': {}},
  'low_belt_pyramids': {'female': {}, 'male': {}},
  'low_belt_rounds': {'female': {}, 'male': {}},
  'low_belt_western': {'female': {}, 'male': {}},
  'low_blouse_corset': {
    'female': {
      'red handInHand':
          'emoContempt 61, emoHollowDread 61, emoUnimpressed 61, '
          'leanWall 61, poseArmsFolded 61, poseArmsFoldedMirror 61',
      'yellow armInHead': 'poseArmOnHead 35, poseArmOnHeadMirror 35',
      'yellow handInHand':
          'stance 45, limitSteelRush 32, energyFire 27, energyHold 27',
      'yellow sleeveInHead': 'dead 34',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 32, poseArmOnHeadMirror 32',
      'yellow armInLeg': 'swimOut 26',
      'yellow handInHand':
          'poseArmsFoldedMirror 38, standArmsCrossed 37, ropeClimb 33, '
          'energyHold 32, energyFire 30, limitSteelRush 29, '
          'standCrossedRock 29',
    },
  },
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
  'low_blouse_pinafore': {
    'female': {
      'yellow handInHand':
          'emoContempt 33, emoHollowDread 33, emoUnimpressed 33, '
          'leanWall 33, poseArmsFolded 33, poseArmsFoldedMirror 33, '
          'emoShyness 26',
    },
    'male': {
      'yellow handInHand': 'standArmsCrossed 30, standCrossedRock 29',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_blouse_plaid_puff': {
    'female': {},
    'male': {'yellow handInHand': 'standArmsCrossed 26, standCrossedRock 26'},
  },
  'low_blouse_ribbon': {
    'female': {'yellow handInHand': 'poseHemKickMirror 32'},
    'male': {'yellow handInHand': 'standCrossedRock 39, standArmsCrossed 31'},
  },
  'low_body_velvet_lace': {'female': {}, 'male': {}},
  'low_bomber_clear': {'female': {}, 'male': {}},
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
  'low_boot_riding': {'female': {}, 'male': {}},
  'low_boot_shearling': {'female': {}, 'male': {}},
  'low_boot_slouch': {'female': {}, 'male': {}},
  'low_boot_snow': {'female': {}, 'male': {}},
  'low_boot_tall': {'female': {}, 'male': {}},
  'low_boot_wrestling': {'female': {}, 'male': {}},
  'low_breeches_parade': {'female': {}, 'male': {}},
  'low_cami_flowers': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_cami_honeycomb': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_cami_lace': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_cami_roses': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_cardigan_checker': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 29',
      'yellow armInTrunk':
          'swimOut 50, ledgeQuickUp 46, ledgeJumpUp 38, ledgeQuickUpRun 35, '
          'lie 34, robot 33, ledgeJumpUpRun 31',
      'yellow handInHand': 'energyHold 26',
      'yellow hemInLeg': 'wallClimb 33, emoSulk 31',
    },
    'male': {
      'red armInTrunk': 'swimOut 63',
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 29',
      'yellow armInTrunk':
          'ledgeQuickUp 60, ledgeJumpUp 52, lie 44, robot 44, '
          'ledgeJumpUpRun 32, ledgeQuickUpRun 29',
      'yellow handInHand': 'ropeClimb 28, energyHold 27, energyFire 26',
      'yellow hemInLeg':
          'kickHighRound 37, wallClimb 37, shortDropBounce 33, '
          'kickSideDouble 32, kneelChildTalk 27, repairCrouch 27',
    },
  },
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
  'low_cardigan_skulls': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow armInTrunk': 'swimOut 39, ledgeQuickUp 34, ledgeJumpUp 26',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 52, ledgeQuickUp 51, ledgeJumpUp 43, lie 35, robot 34',
      'yellow hemInLeg':
          'kickHighRound 42, dramaCartwheel 41, wallClimb 37, '
          'kneelChildTalk 35, hatchIn 32, repairCrouch 28, '
          'kickSideDouble 27, limitOverdrive 26, shortDropBounce 26',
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
  'low_cargos_two_tone': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
    },
  },
  'low_chaps_cow': {
    'female': {'yellow legInLeg': 'brooklyn 31, fila 26'},
    'male': {'yellow legInLeg': 'brooklyn 34, fila 27'},
  },
  'low_clear_biker': {
    'female': {},
    'male': {
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_clear_bound': {'female': {}, 'male': {}},
  'low_clear_bubble': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_clear_dress_photos': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_clear_dress_zip': {'female': {}, 'male': {}},
  'low_clear_mac': {
    'female': {
      'red armInHead': 'fall 72, ledgeDrop 62',
      'red armInLeg':
          'doubleJump 82, swimOut 72, ledgeClimbUp 67, shortSpinDrop 62',
      'red handInHand': 'standArmsCrossed 61, standCrossedRock 61',
      'red sleeveInHead': 'dead 82, fall 63',
      'yellow armInHead': 'clubCheer 41, ropeClimb 40, swordCut 34',
      'yellow armInLeg':
          'kickHighRound 59, standUp 59, sit 58, boxPickUp 48, '
          'boxPutDown 47, repairCrouch 45, fallCurlUp 42, pushUp 42, '
          'shortWideRock 41, partyCrawl 36, groundPoundStart 33, minePlace 32',
      'yellow armInTrunk': 'sweep 27',
      'yellow handInHand': 'stance 35',
      'yellow hemInLeg':
          'dramaCartwheel 33, groundPoundLand 32, doubleJump 30, emoSulk 30, '
          'wallKickLeft 28, wallClimb 27',
      'yellow sleeveInHead':
          'ropeClimb 58, ledgeDrop 52, swordCut 50, clubCheer 47, '
          'poseArmOnHead 35, poseArmOnHeadMirror 35, chainClubB 29',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 62',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'emoShock 62, stance 62',
      'red sleeveInHead': 'ropeClimb 63',
      'yellow armInHead':
          'clubCheer 47, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'standCrossedRock 31, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 48, poseArmOnHead 45, poseArmOnHeadMirror 45, '
          'swordCut 41, clubCheer 37, chainClubB 31, swordStance 28, '
          'energyFinger 27',
    },
  },
  'low_clear_popper': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_clear_skirt': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 270, shortSpinDrop 252, kickHandstand 238, '
          'kickSpinHigh 215, fallDiveOver 178, kickFront 176, lie 93, '
          'poseSitBackMirror 92, wallClimb 91, hatchOut 90, offBalance 90, '
          'getUp 89, kickKungFu 89, sit 89, fallThrownBack 88, hatchIn 88, '
          'seizaBow 88, fall 87, crawl 86, dogeza 86, doubleJump 86, '
          'kickSpinBack 86, secondHop 84, fallCurlUp 83, ladderClimb 81, '
          'standUp 81, fallSlipGetUp 79, fallSlipFeetUp 78, '
          'groundPoundStart 78, kickSnap 78, ladderClimbTop 78, '
          'dramaSplits 77, repairCrouch 77, fallKneesHands 76, landHard 76, '
          'pushUp 76, bedGetIn 74, fallWornOut 74, groundPoundLand 71, '
          'jumpBigForward 71, stoolOff 71, wallKickLeft 69, runCrash 68, '
          'stoolIdle 66, partyCrawl 65, longJump 64, wallKickRight 64, '
          'benchSit 63, minePlace 63, revive 63, stackKnockedOver 63, '
          'benchUp 62, boxDuck 62, poseSitBack 62, stoolDrink 62, '
          'bedGetUp 59, fallBuckle 57, jumpBig 56, stoolSit 54, boxPickUp 52',
      'yellow clothOffFloor':
          'landHard 204, seizaBow 130, emoGrief 126, crawl 108, '
          'fallSlipGetUp 100, dogeza 94, kneel 88, fallCollapse 85, '
          'emoLoneliness 81, fallFaceFirst 77, fallKneesHands 70, sadKneel 59',
      'yellow legThroughCloth':
          'groundPoundFall 49, kickHighRound 46, kneelChildTalk 43, '
          'kneelChildUp 42, kneelToChild 42, shrineBow 41, dramaHairToss 40, '
          'ledgeClimbUp 36, stackGetUp 36, kneel 34, boxPutDown 27, '
          'shortDropBounce 22, fallTripReach 21, kickJump 21, emoGrief 16, '
          'fallBellySlide 16, fallFaceFirst 15, runningMan 13, emoSulk 12, '
          'cheerFlip 11',
    },
    'male': {
      'red legThroughCloth':
          'shortKickSpin 281, shortSpinDrop 263, kickSpinHigh 220, '
          'kickFront 167, ladderClimbTop 103, poseSitBack 96, fallCurlUp 95, '
          'fallSlipFeetUp 95, fallSlipGetUp 95, runCrash 95, sit 95, '
          'hatchIn 94, ladderClimb 94, offBalance 94, hatchOut 92, '
          'kickHandstand 91, minePlace 91, poseSitBackMirror 91, '
          'seizaBow 91, groundPoundStart 89, crawl 87, longJump 87, '
          'secondHop 87, fall 86, bedGetIn 85, doubleJump 85, '
          'fallThrownBack 85, bedGetUp 84, dogeza 84, wallClimb 83, '
          'kickJump 82, stoolOff 81, stoolSit 81, standUp 80, '
          'wallKickRight 80, getUp 79, kickKungFu 79, partyCrawl 79, '
          'boxDuck 78, emoSulk 78, groundPoundLand 78, boxPickUp 77, '
          'stoolIdle 76, kickSpinBack 73, lie 73, stackKnockedOver 73, '
          'wallKickLeft 73, benchUp 72, landHard 72, benchSit 71, '
          'kickSnap 70, repairCrouch 70, fallWornOut 68, pushUp 68, '
          'stackGetUp 67, boxPutDown 63, stoolDrink 63, shortDropBounce 61, '
          'revive 57, fallBuckle 53',
      'yellow clothOffFloor':
          'landHard 191, crawl 162, emoGrief 114, fallKneesHands 108, '
          'seizaBow 93, dogeza 91, fallCollapse 86, fallBuckle 75, '
          'emoLoneliness 68, fallFaceFirst 68',
      'yellow legThroughCloth':
          'sofaFlop 52, dramaHairToss 51, jumpBig 51, fallKneesHands 49, '
          'groundPoundFall 49, cheerFlip 43, fallTripReach 43, emoGrief 42, '
          'kneel 41, jumpBigForward 38, sadKneel 34, kneelChildTalk 28, '
          'kneelChildUp 28, kneelToChild 28, kickHighRound 26, '
          'emoLoneliness 22, dramaSplits 21, land 20',
    },
  },
  'low_clear_skirt_photos': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 270, shortSpinDrop 251, kickSpinHigh 209, '
          'kickHandstand 186, kickFront 152, dramaSplits 130, '
          'dramaCartwheel 115, dogeza 93, offBalance 93, pushUp 92, '
          'fallThrownBack 91, kickKungFu 88, poseSitBackMirror 88, '
          'kickSpinBack 87, secondHop 82, crawl 81, doubleJump 81, '
          'fallCurlUp 80, groundPoundLand 80, fall 79, fallKneesHands 79, '
          'ladderClimb 79, landHard 79, repairCrouch 79, minePlace 78, '
          'sit 77, kickSnap 76, stoolIdle 76, bedGetIn 75, bedGetUp 75, '
          'groundPoundStart 75, longJump 75, stoolOff 75, stoolSit 75, '
          'fallSlipGetUp 74, kickJump 74, stoolDrink 74, wallClimb 74, '
          'wallKickLeft 73, wallKickRight 73, hatchOut 70, getUp 69, '
          'fallWornOut 68, ladderClimbTop 68, hatchIn 66, seizaBow 65, '
          'standUp 65, fallSlipFeetUp 64, boxDuck 63, runCrash 63, '
          'shrineBow 63, benchUp 62, sofaFlop 62, benchSit 61, '
          'benchLaugh 60, jumpBigForward 60, partyCrawl 60, fallBuckle 59, '
          'poseSitBack 59, stackKnockedOver 57, lie 56, groundPoundFall 55, '
          'benchListen 53, revive 53, swimOut 53, boxPutDown 51, jumpBig 51',
      'yellow clothOffFloor':
          'landHard 143, seizaBow 116, emoGrief 110, crawl 103, '
          'fallSlipGetUp 86, kneel 81, fallCollapse 78, dogeza 75, '
          'emoLoneliness 74, fallFaceFirst 68, fallKneesHands 60',
      'yellow legThroughCloth':
          'tableListen 50, emoGrief 47, boxPickUp 46, stackGetUp 46, '
          'emoSulk 45, dramaHairToss 40, kneelChildTalk 39, kneelChildUp 39, '
          'kneelToChild 39, kickHighRound 34, kneel 33, land 25, '
          'shortDropBounce 25, ledgeClimbUp 24, fallTripReach 21, '
          'emoLoneliness 18, kickLowFlurry 16, runningMan 15, riverKnees 14, '
          'cheerFlip 12, kickPunt 12',
    },
    'male': {
      'red legThroughCloth':
          'shortSpinDrop 261, kickHandstand 188, ladderClimb 95, '
          'offBalance 95, pushUp 95, stackGetUp 94, dogeza 93, '
          'fallCurlUp 93, groundPoundStart 93, fallSlipFeetUp 92, '
          'stoolOff 91, fallThrownBack 90, hatchOut 90, kickSpinHigh 90, '
          'crawl 89, hatchIn 89, poseSitBackMirror 89, ladderClimbTop 87, '
          'fall 86, stoolDrink 86, doubleJump 85, groundPoundLand 84, '
          'longJump 83, secondHop 83, poseSitBack 82, sit 82, boxDuck 81, '
          'kickJump 81, runCrash 81, stoolIdle 81, getUp 80, kickKungFu 80, '
          'minePlace 80, seizaBow 80, benchUp 79, wallKickLeft 79, '
          'wallKickRight 79, bedGetUp 78, fallWornOut 78, landHard 78, '
          'repairCrouch 78, shortKickSpin 78, stackKnockedOver 78, '
          'dramaSplits 77, jumpBig 77, kickFront 77, stoolSit 77, '
          'emoSulk 76, bedGetIn 75, benchSit 74, wallClimb 74, '
          'kickSpinBack 72, kickSnap 70, revive 70, standUp 68, '
          'fallBuckle 66, lie 66, boxPickUp 61, boxPutDown 60, sofaFlop 58, '
          'fallSlipGetUp 56, fallKneesHands 53',
      'yellow clothOffFloor':
          'crawl 162, landHard 125, emoGrief 93, seizaBow 88, '
          'fallCollapse 79, dogeza 70, fallFaceFirst 67, fallKneesHands 66, '
          'emoLoneliness 61',
      'yellow legThroughCloth':
          'partyCrawl 52, groundPoundFall 46, cheerFlip 41, kneel 38, '
          'dramaHairToss 37, kneelChildUp 29, kneelToChild 29, sadKneel 29, '
          'shortDropBounce 29, kickHighRound 28, emoLoneliness 26, '
          'kneelChildTalk 26, emoGrief 25, land 25, jumpBigForward 14',
    },
  },
  'low_clear_tee': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_clear_trousers': {'female': {}, 'male': {}},
  'low_corset_brocade': {'female': {}, 'male': {}},
  'low_corset_buckles': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_corset_gloss_plates': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_corset_satin': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_corset_splatter': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_crop_bow_edge': {'female': {}, 'male': {}},
  'low_crop_checks_lace': {'female': {}, 'male': {}},
  'low_crop_fangs': {
    'female': {
      'yellow handInHand':
          'emoContempt 29, emoHollowDread 29, emoUnimpressed 29, '
          'leanWall 29, poseArmsFolded 29, poseArmsFoldedMirror 29',
    },
    'male': {'yellow handInHand': 'emoHollowDread 32, poseArmsFoldedMirror 30'},
  },
  'low_crop_kitten': {'female': {}, 'male': {}},
  'low_crop_ribbon_dots': {'female': {}, 'male': {}},
  'low_crop_slant': {'female': {}, 'male': {}},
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
          'phonePickUpLeft 12, poseHipsBack 12, pull 12, rideOllie_s34 12, '
          'rideStand_b51 12, runStop 12, stepForward 12, doorOpen 11, '
          'emoSpirited 11, fieldSway 11, poseWallLeanMirror 11, '
          'shortLeanBack 11, sofaFlop 11, walkBouncy 11',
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
          'poseLeanThighMirror 14, emoRage 13, limitOverdrive 13, '
          'phonePickUp 11, phonePickUpLeft 11',
    },
  },
  'low_dress_top_cord': {
    'female': {'yellow handInHand': 'poseHemKickMirror 32, poseHandsFront 27'},
    'male': {'yellow handInHand': 'standCrossedRock 30'},
  },
  'low_dress_top_flowers': {'female': {}, 'male': {}},
  'low_dress_top_keyhole': {
    'female': {},
    'male': {
      'yellow handInHand':
          'poseArmsFoldedMirror 35, standCrossedRock 34, standArmsCrossed 33',
    },
  },
  'low_dress_top_puff': {
    'female': {'yellow sleeveInHead': 'ropeClimb 31'},
    'male': {
      'yellow sleeveInHead':
          'ropeClimb 34, poseArmOnHead 30, poseArmOnHeadMirror 30',
    },
  },
  'low_dress_top_rainbow': {
    'female': {
      'yellow handInHand':
          'emoHollowDread 31, poseArmsFoldedMirror 30, emoContempt 26, '
          'emoUnimpressed 26, leanWall 26, poseArmsFolded 26',
    },
    'male': {'yellow handInHand': 'standCrossedRock 28'},
  },
  'low_dress_top_shimmer': {'female': {}, 'male': {}},
  'low_dress_top_sun': {'female': {}, 'male': {}},
  'low_dress_top_wrap': {'female': {}, 'male': {}},
  'low_dungarees_blocks': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
    },
  },
  'low_dungarees_camo': {
    'female': {},
    'male': {'yellow hemInLeg': 'shortDropBounce 26'},
  },
  'low_dungarees_canvas': {
    'female': {},
    'male': {'yellow hemInLeg': 'shortDropBounce 26'},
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
  'low_flares_snake': {
    'female': {
      'red legInLeg': 'breakCross 64',
      'yellow legInLeg':
          'maskFeetB 57, brooklyn 40, fieldKnees 38, fieldWings 32, '
          'gogoStep 32, mixWings 32, fila 30, wop 30, singSway 29, '
          'brooklynB 27, riverKnees 27, smurf 27',
      'yellow underFloor':
          'ridePush 35, ridePush_s30 35, ridePush_s34 35, ridePush_s40 35, '
          'ridePush_s60 35, ridePush_s80 35, rideOllie_b51 31, '
          'rideOllie_b47 30, rideOllie_b42 29, rideOllie_b36 28',
    },
    'male': {
      'yellow armInLeg': 'swimOut 35',
      'yellow legInLeg':
          'breakCross 57, sleep 49, maskFeetB 43, riverKnees 36, '
          'brooklyn 34, brooklynB 34, fieldKnees 33, mixWings 30, '
          'singSway 30, smurf 29, wop 28, breakRock 26, fila 26',
      'yellow underFloor':
          'ridePush 40, ridePush_s30 40, ridePush_s34 40, ridePush_s40 40, '
          'ridePush_s60 40, ridePush_s80 40, rideOllie_b51 35, '
          'rideOllie_b47 34, rideOllie_b42 33, rideOllie_b36 32',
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
  'low_glasses_copper_small': {'female': {}, 'male': {}},
  'low_glasses_goggles_brass': {
    'female': {'yellow armInWorn': 'dramaNails 33'},
    'male': {'yellow armInWorn': 'dramaNails 28'},
  },
  'low_glasses_goggles_brass_up': {
    'female': {
      'yellow armInWorn':
          'emoTease 42, emoSleepiness 35, dramaHideFace 34, emoCrying 34, '
          'emoGrief 34, emoJoyTears 34, emoShame 34, wipeBrow 29',
    },
    'male': {
      'yellow armInWorn':
          'sleep 46, emoPanic 36, emoTease 33, dogeza 30, poseHandInHair 30, '
          'wipeBrow 30, poseHandInHairMirror 29, emoSleepiness 28, '
          'emoCrying 27, emoJoyTears 27',
    },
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
  'low_glasses_visor_tint': {
    'female': {'yellow armInWorn': 'dramaNails 27'},
    'male': {
      'yellow armInWorn':
          'emoEmbarrassment 30, dramaNails 28, emoAdoration 26, emoShock 26',
    },
  },
  'low_halter_bat': {'female': {}, 'male': {}},
  'low_halter_butterfly': {'female': {}, 'male': {}},
  'low_halter_cow': {'female': {}, 'male': {}},
  'low_halter_flames': {'female': {}, 'male': {}},
  'low_halter_mail': {'female': {}, 'male': {}},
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
  'low_hat_beret_fur': {
    'female': {
      'yellow armInWorn':
          'emoBoredom 60, emoConfusion 60, emoFlirtyWink 60, emoPanic 60, '
          'emoTerror 60, poseHandsBehindHead 60, emoNervousLaugh 59, '
          'poseHandInHairMirror 56, poseArmOnHead 53, poseHandInHair 53, '
          'standScratchHead 52, poseArmOnHeadMirror 43, dramaHideFace 36, '
          'emoCrying 36, emoDizzy 36, emoGrief 36, emoJoyTears 36, '
          'emoShame 36, emoSleepiness 36, emoTease 36, poseLookout 36, '
          'poseLookoutMirror 36, wipeBrow 36, emoFrustration 30',
    },
    'male': {
      'red armInWorn':
          'emoBoredom 73, emoConfusion 73, emoFlirtyWink 73, '
          'emoNervousLaugh 73, emoTerror 73, poseArmOnHead 73, '
          'poseArmOnHeadMirror 73, poseHandsBehindHead 73, '
          'standScratchHead 73, emoPanic 62',
      'yellow armInWorn':
          'poseHandInHairMirror 60, poseHandInHair 57, sleep 49, '
          'emoDizzy 39, dramaHairBounce 37, emoCrying 37, emoFrustration 37, '
          'emoJoyTears 37, emoSleepiness 37, fall 37, lookout 37, '
          'poseLookout 37, poseLookoutMirror 37, poseWallLean 37, '
          'poseWallLeanMirror 37, wipeBrow 37, ledgeDrop 28',
      'yellow hairInBody': 'poseArmOnHead 41, poseArmOnHeadMirror 41, fall 31',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'fallWornOut 60, fallBackSplash 48, stackKnockedOver 48, '
          'fallThrownBack 46, fallDespair 36, fallFaceFirst 36, getUp 36, '
          'koLying 36, fallCollapse 34, fallBellySlide 28, lie 26',
    },
  },
  'low_hat_bicorne': {
    'female': {
      'red armInWorn':
          'emoConfusion 82, emoNervousLaugh 82, poseArmOnHead 82, '
          'poseArmOnHeadMirror 82, emoBoredom 81, emoFlirtyWink 81, '
          'emoPanic 81, emoTerror 81, poseHandInHair 81, '
          'poseHandInHairMirror 81, poseHandsBehindHead 81',
      'yellow armInWorn':
          'fall 59, standScratchHead 57, ledgeDrop 56, dramaHideFace 31, '
          'emoGrief 31, emoShame 31, emoCrying 27',
      'yellow hairInBody': 'fall 31, poseArmOnHead 29, poseArmOnHeadMirror 29',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 100, poseArmOnHeadMirror 100, poseHandInHair 99, '
          'poseHandInHairMirror 99, standScratchHead 96, fall 91, '
          'ledgeDrop 87, emoConfusion 78, emoPanic 78, emoNervousLaugh 77, '
          'emoBoredom 74, emoFlirtyWink 74, emoTerror 74, '
          'poseHandsBehindHead 74',
      'yellow armInWorn':
          'sleep 46, clapHigh 43, victoryClap 42, clubCheer 33, '
          'emoFrustration 30, wallKickLeft 28, wallKickRight 28',
      'yellow hairInBody':
          'fall 42, bigWave 41, clapHigh 41, victoryClap 41, '
          'wallKickLeft 36, ledgeDrop 35, wallKickRight 35, '
          'poseArmOnHead 34, poseArmOnHeadMirror 34, doubleJump 31',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor': 'fallWornOut 36',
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
  'low_hat_cap_spikes': {
    'female': {
      'red armInWorn': 'standScratchHead 66, emoTease 62',
      'yellow armInWorn':
          'wipeBrow 60, emoBoredom 57, emoFlirtyWink 57, emoTerror 57, '
          'poseHandsBehindHead 57, emoConfusion 56, emoNervousLaugh 56, '
          'emoEmbarrassment 47, emoPanic 40, dramaHideFace 33, '
          'emoAdoration 33, emoCrying 33, emoGrief 33, emoJoyTears 33, '
          'emoShame 33, emoShock 33, emoSleepiness 33, poseHandInHair 30, '
          'poseHandInHairMirror 30, poseArmOnHead 28, poseArmOnHeadMirror 28',
      'yellow wornUnderFloor': 'fallFaceFirst 42',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 72, emoConfusion 70, emoNervousLaugh 69, '
          'emoBoredom 67, emoTerror 67, poseArmOnHead 67, '
          'poseArmOnHeadMirror 67, poseHandsBehindHead 67, emoFlirtyWink 64',
      'red wornUnderFloor':
          'fallFaceFirst 66, fallDespair 65, fallCollapse 62, '
          'fallBellySlide 61',
      'yellow armInWorn':
          'emoPanic 37, dramaHideFace 35, emoCrying 35, emoGrief 35, '
          'emoJoyTears 35, emoShame 35, emoSleepiness 35, emoTease 35, '
          'poseHandInHair 35, poseHandInHairMirror 35, sleep 35, wipeBrow 35',
      'yellow hairInBody': 'poseArmOnHead 34, poseArmOnHeadMirror 34',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
    },
  },
  'low_hat_chef': {
    'female': {
      'red armInWorn':
          'emoNervousLaugh 103, emoBoredom 102, emoConfusion 102, '
          'emoFlirtyWink 102, emoTerror 102, poseHandsBehindHead 102, '
          'poseHandInHairMirror 84, poseArmOnHeadMirror 83, '
          'poseHandInHair 83, emoPanic 82, poseArmOnHead 78, '
          'standScratchHead 69, emoSleepiness 67, emoCrying 66, '
          'emoJoyTears 66, dramaHideFace 65, emoGrief 65, emoShame 65',
      'yellow armInWorn':
          'emoTease 57, poseLookout 57, poseLookoutMirror 57, emoDizzy 56, '
          'emoFrustration 56, wipeBrow 49, poseWallLean 44, '
          'poseWallLeanMirror 44, fall 35, lookout 26',
      'yellow hairInBody': 'poseArmOnHead 26',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHeadMirror 120, standScratchHead 118, poseArmOnHead 115, '
          'emoConfusion 114, emoNervousLaugh 114, emoBoredom 109, '
          'emoFlirtyWink 109, emoTerror 109, poseHandsBehindHead 109, '
          'poseHandInHairMirror 99, poseHandInHair 95, emoPanic 87, '
          'emoFrustration 70, emoDizzy 69, sleep 66, poseLookout 62, '
          'poseLookoutMirror 62',
      'yellow armInWorn':
          'poseWallLeanMirror 58, fall 57, poseWallLean 56, emoCrying 37, '
          'emoJoyTears 37, emoSleepiness 37, lookout 37, wipeBrow 37, '
          'ledgeDrop 31',
      'yellow hairInBody': 'fall 40, poseArmOnHead 39, poseArmOnHeadMirror 39',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'fallWornOut 48, fallDespair 36, fallFaceFirst 36, '
          'fallBackSplash 34, fallCollapse 34, stackKnockedOver 34, '
          'fallThrownBack 33, fallBellySlide 28',
    },
  },
  'low_hat_clear_brim': {
    'female': {
      'red armInWorn':
          'emoConfusion 63, emoNervousLaugh 63, standScratchHead 63',
      'yellow armInWorn':
          'emoBoredom 60, emoFlirtyWink 60, emoTerror 60, '
          'poseHandsBehindHead 60, emoCrying 48, emoAdoration 47, '
          'emoEmbarrassment 47, emoShock 47, emoSleepiness 47, '
          'emoJoyTears 46, wipeBrow 46, emoTease 44, dramaHideFace 42, '
          'emoGrief 42, emoShame 42, dogeza 41, swagShades 40, emoPanic 38, '
          'poseHandInHair 38, poseHandInHairMirror 38, poseArmOnHead 36, '
          'poseArmOnHeadMirror 36, poseLookout 35, poseLookoutMirror 35, '
          'emoDizzy 34, emoFrustration 34, sweep 29',
    },
    'male': {
      'red armInWorn':
          'emoConfusion 79, emoNervousLaugh 77, emoBoredom 75, '
          'emoFlirtyWink 75, emoTerror 75, poseHandsBehindHead 75, '
          'standScratchHead 75, poseArmOnHead 65, poseArmOnHeadMirror 65, '
          'emoCrying 64, emoJoyTears 64, emoPanic 64, emoSleepiness 64, '
          'wipeBrow 62',
      'red wornUnderFloor':
          'fallWornOut 74, fallBackSplash 66, fallThrownBack 66, '
          'stackKnockedOver 66, getUp 63, koLying 61',
      'yellow armInWorn':
          'poseHandInHair 59, poseHandInHairMirror 59, dramaHideFace 58, '
          'emoGrief 58, emoShame 58, emoTease 56, sleep 50, emoDizzy 45, '
          'emoFrustration 45, poseLookout 44, poseLookoutMirror 44, '
          'emoEmbarrassment 42, dogeza 39, phoneHangUp 36, '
          'phoneHangUpLeft 36, phoneListen 36, phoneListenLeft 36, '
          'phonePickUp 36, phonePickUpLeft 36, phoneTalk 36, '
          'phoneTalkLeft 36, emoAdoration 34, poseWallLean 34, '
          'poseWallLeanMirror 34, swagShades 34, sweep 34, emoShock 30, '
          'fall 26',
      'yellow hairInBody': 'poseArmOnHead 37, poseArmOnHeadMirror 37',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'fallDespair 59, fallFaceFirst 59, fallCollapse 57, lie 56, '
          'fallBellySlide 52, ko 44, revive 30',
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
  'low_hat_fez': {
    'female': {
      'red armInWorn':
          'poseHandInHairMirror 66, poseHandInHair 65, emoPanic 64, '
          'poseArmOnHead 62, poseArmOnHeadMirror 62',
      'yellow armInWorn':
          'emoConfusion 42, emoNervousLaugh 40, standScratchHead 35, '
          'emoBoredom 34, emoFlirtyWink 34, emoTerror 34, '
          'poseHandsBehindHead 34, dramaHideFace 33, emoCrying 33, '
          'emoGrief 33, emoShame 33, emoJoyTears 32, emoSleepiness 32, '
          'emoTease 27',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 80, poseHandInHairMirror 80, '
          'poseArmOnHeadMirror 78, poseHandInHair 72, standScratchHead 62',
      'yellow armInWorn':
          'emoConfusion 54, emoNervousLaugh 53, emoBoredom 50, '
          'emoFlirtyWink 50, emoTerror 50, poseHandsBehindHead 50, '
          'emoPanic 46, emoFrustration 39, emoDizzy 38, fall 38, '
          'poseLookout 33, poseLookoutMirror 32, sleep 31',
      'yellow hairInBody': 'poseArmOnHeadMirror 43, fall 31, poseArmOnHead 28',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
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
          'emoTease 44, wipeBrow 41, phoneHangUp 31, phoneHangUpLeft 31, '
          'phoneListen 31, phoneListenLeft 31, phonePickUp 31, '
          'phonePickUpLeft 31, phoneTalk 31, phoneTalkLeft 31, sweep 31',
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
          'phoneHangUp 48, phoneHangUpLeft 48, phoneListen 48, '
          'phoneListenLeft 48, phonePickUp 48, phonePickUpLeft 48, '
          'phoneTalk 48, phoneTalkLeft 48, fall 40, emoAdoration 36, '
          'emoShock 36, dogeza 34, lookout 34, ledgeDrop 33, swagShades 26, '
          'sweep 26',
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
          'lookout 39, phoneHangUp 39, phoneHangUpLeft 39, phoneListen 39, '
          'phoneListenLeft 39, phonePickUp 39, phonePickUpLeft 39, '
          'phoneTalk 39, phoneTalkLeft 39, poseWallLean 39, '
          'poseWallLeanMirror 39, dramaHairBounce 36, emoGuilt 31',
      'yellow hairInBody':
          'ledgeDrop 42, poseArmOnHeadMirror 38, fall 35, poseArmOnHead 31',
      'yellow wornUnderFloor':
          'fallWornOut 59, fallFaceFirst 58, fallBackSplash 57, '
          'fallDespair 56, fallThrownBack 56, fallBellySlide 55, '
          'fallCollapse 55, stackKnockedOver 55, koLying 53, getUp 51, '
          'lie 46, ko 33',
    },
  },
  'low_hat_hard': {
    'female': {
      'red armInWorn':
          'emoConfusion 67, emoNervousLaugh 67, emoBoredom 66, '
          'emoFlirtyWink 66, emoTerror 66, poseHandsBehindHead 66',
      'yellow armInWorn':
          'poseArmOnHead 53, poseArmOnHeadMirror 53, poseHandInHair 53, '
          'poseHandInHairMirror 53, emoPanic 51, standScratchHead 45, '
          'dramaHideFace 34, emoCrying 34, emoGrief 34, emoJoyTears 34, '
          'emoShame 34, emoSleepiness 34, emoTease 34, emoDizzy 31, '
          'emoFrustration 31, poseLookout 30, poseLookoutMirror 30, '
          'wipeBrow 29',
    },
    'male': {
      'red armInWorn':
          'emoConfusion 81, standScratchHead 81, emoNervousLaugh 80, '
          'poseArmOnHead 79, poseArmOnHeadMirror 79, emoBoredom 77, '
          'emoFlirtyWink 77, emoTerror 77, poseHandsBehindHead 77, '
          'poseHandInHair 68, poseHandInHairMirror 68',
      'yellow armInWorn':
          'emoPanic 58, sleep 47, emoDizzy 37, emoFrustration 35, '
          'emoSleepiness 34, poseLookout 34, poseLookoutMirror 34, '
          'emoCrying 31, emoJoyTears 30',
      'yellow hairInBody': 'poseArmOnHead 37, poseArmOnHeadMirror 37',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'fallDespair 45, fallFaceFirst 45, fallCollapse 43, '
          'fallBellySlide 37, fallWornOut 37, stackKnockedOver 27, '
          'fallBackSplash 26, fallThrownBack 26',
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
          'phoneHangUp 30, phoneHangUpLeft 30, phoneListen 30, '
          'phoneListenLeft 30, phonePickUp 30, phonePickUpLeft 30, '
          'phoneTalk 30, phoneTalkLeft 30, poseLookout 30, '
          'poseLookoutMirror 30, poseWallLean 26, poseWallLeanMirror 26',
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
          'dramaHideFace 41, emoGrief 40, emoShame 40, phoneHangUp 38, '
          'phoneHangUpLeft 38, phoneListen 38, phoneListenLeft 38, '
          'phonePickUp 38, phonePickUpLeft 38, phoneTalk 38, '
          'phoneTalkLeft 38, sweep 37, poseLookout 33, poseLookoutMirror 33, '
          'ropeClimb 28',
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
  'low_hat_night': {
    'female': {
      'red armInWorn':
          'emoPanic 89, emoConfusion 85, emoNervousLaugh 83, '
          'poseHandInHairMirror 81, emoBoredom 80, emoFlirtyWink 80, '
          'emoTerror 80, poseHandsBehindHead 80, poseArmOnHeadMirror 78, '
          'poseArmOnHead 75, standScratchHead 73',
      'yellow armInWorn':
          'fall 52, poseHandInHair 51, emoCrying 36, emoJoyTears 36, '
          'emoSleepiness 36, emoTease 32, dramaHideFace 31, emoGrief 31, '
          'emoShame 31, wipeBrow 27',
      'yellow hairInBody': 'fall 28',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHeadMirror 126, poseArmOnHead 90, emoConfusion 88, '
          'emoNervousLaugh 86, poseHandInHairMirror 86, emoBoredom 83, '
          'emoFlirtyWink 83, emoTerror 83, poseHandsBehindHead 83, fall 82, '
          'standScratchHead 75, emoPanic 61',
      'yellow armInWorn':
          'poseHandInHair 37, sleep 31, dramaHideFace 29, emoCrying 29, '
          'emoGrief 29, emoJoyTears 29, emoShame 29, emoSleepiness 29, '
          'poseLookout 29, poseLookoutMirror 26',
      'yellow hairInBody': 'fall 39, poseArmOnHead 34, poseArmOnHeadMirror 34',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
    },
  },
  'low_hat_patrol': {
    'female': {
      'red armInWorn': 'standScratchHead 66',
      'yellow armInWorn':
          'wipeBrow 55, emoConfusion 51, emoNervousLaugh 49, emoBoredom 47, '
          'emoFlirtyWink 47, emoTerror 47, poseHandsBehindHead 47, '
          'emoCrying 41, emoJoyTears 41, emoTease 41, emoSleepiness 40, '
          'dramaHideFace 36, emoGrief 36, emoShame 36, emoPanic 34, '
          'poseHandInHair 33, poseHandInHairMirror 33, emoEmbarrassment 32, '
          'emoAdoration 31, emoShock 31, poseLookout 26, poseLookoutMirror 26',
      'yellow hairInBody': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
    },
    'male': {
      'red armInWorn':
          'emoNervousLaugh 66, emoConfusion 65, emoBoredom 62, '
          'emoFlirtyWink 62, emoTerror 62, poseHandsBehindHead 62, '
          'standScratchHead 62',
      'yellow armInWorn':
          'poseArmOnHead 58, poseArmOnHeadMirror 58, emoPanic 48, '
          'poseHandInHair 42, poseHandInHairMirror 42, sleep 42, '
          'poseLookout 36, poseLookoutMirror 36, dramaHideFace 35, '
          'emoCrying 35, emoFrustration 35, emoGrief 35, emoJoyTears 35, '
          'emoShame 35, emoSleepiness 35, emoTease 35, wipeBrow 35, '
          'emoDizzy 34, lookout 29, poseWallLean 27, poseWallLeanMirror 27',
      'yellow hairInBody': 'poseArmOnHead 41, poseArmOnHeadMirror 41',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'fallDespair 33, fallFaceFirst 33, fallCollapse 31, '
          'fallBellySlide 28',
    },
  },
  'low_hat_peaked': {
    'female': {
      'yellow armInWorn':
          'emoBoredom 46, emoConfusion 46, emoCrying 46, emoFlirtyWink 46, '
          'emoJoyTears 46, emoTerror 46, poseHandsBehindHead 46, '
          'wipeBrow 46, emoNervousLaugh 45, emoSleepiness 45, emoTease 45, '
          'dramaHideFace 42, emoGrief 42, emoShame 42, standScratchHead 39, '
          'emoDizzy 38, emoFrustration 38, emoPanic 35, poseArmOnHead 31, '
          'poseArmOnHeadMirror 31, poseHandInHair 30, '
          'poseHandInHairMirror 30, poseWallLean 28, poseWallLeanMirror 28',
      'yellow hairInBody': 'poseArmOnHead 28, poseArmOnHeadMirror 27',
    },
    'male': {
      'yellow armInWorn':
          'emoBoredom 55, emoConfusion 55, emoFlirtyWink 55, '
          'emoNervousLaugh 55, emoTerror 55, poseArmOnHead 55, '
          'poseArmOnHeadMirror 55, poseHandInHair 55, '
          'poseHandInHairMirror 55, poseHandsBehindHead 55, sleep 55, '
          'standScratchHead 55, emoPanic 53, emoDizzy 49, emoFrustration 49, '
          'emoCrying 48, emoJoyTears 48, poseLookout 48, '
          'poseLookoutMirror 48, emoSleepiness 47, lookout 45, wipeBrow 44, '
          'poseWallLean 40, poseWallLeanMirror 40, dramaHideFace 37, '
          'emoGrief 37, emoShame 37, fall 37, ledgeDrop 27',
      'yellow hairInBody':
          'poseArmOnHead 40, poseArmOnHeadMirror 40, fall 38, ledgeDrop 29',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'fallWornOut 57, fallBackSplash 41, fallThrownBack 41, '
          'stackKnockedOver 41, fallDespair 37, fallFaceFirst 37, '
          'fallCollapse 35, fallBellySlide 29, getUp 27',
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
  'low_hat_side_cap': {
    'female': {
      'yellow armInWorn':
          'emoConfusion 36, emoNervousLaugh 35, emoBoredom 33, '
          'emoFlirtyWink 33, emoTerror 33, poseHandsBehindHead 33, '
          'poseArmOnHead 32, poseArmOnHeadMirror 29, emoTease 27, '
          'standScratchHead 26',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 75, poseArmOnHeadMirror 75, standScratchHead 69, '
          'emoConfusion 63, emoNervousLaugh 62',
      'yellow armInWorn':
          'emoBoredom 56, emoFlirtyWink 56, emoTerror 56, '
          'poseHandsBehindHead 56, poseHandInHair 51, '
          'poseHandInHairMirror 51, emoPanic 49, sleep 36',
      'yellow hairInBody': 'poseArmOnHead 35, poseArmOnHeadMirror 35',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
    },
  },
  'low_hat_straw': {
    'female': {
      'yellow armInWorn':
          'standScratchHead 57, emoJoyTears 48, emoTease 48, emoCrying 47, '
          'emoSleepiness 47, wipeBrow 47, dramaHideFace 41, emoGrief 41, '
          'emoShame 41, dogeza 36, emoAdoration 36, emoEmbarrassment 36, '
          'emoShock 36, phoneHangUp 36, phoneHangUpLeft 36, phoneListen 36, '
          'phoneListenLeft 36, phonePickUp 36, phonePickUpLeft 36, '
          'phoneTalk 36, phoneTalkLeft 36, swagShades 36, '
          'emoNervousLaugh 31, emoConfusion 30, emoBoredom 26, '
          'emoFlirtyWink 26, emoTerror 26, poseHandsBehindHead 26',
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
          'emoSleepiness 35, emoTease 35, phoneHangUp 35, '
          'phoneHangUpLeft 35, phoneListen 35, phoneListenLeft 35, '
          'phonePickUp 35, phonePickUpLeft 35, phoneTalk 35, '
          'phoneTalkLeft 35, poseHandInHair 35, poseHandInHairMirror 35, '
          'poseWallLean 35, poseWallLeanMirror 35, ropeClimb 35, '
          'swagShades 35, emoAdoration 32, emoShock 32',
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
          'phoneHangUp 31, phoneHangUpLeft 31, phoneListen 31, '
          'phoneListenLeft 31, phonePickUp 31, phonePickUpLeft 31, '
          'phoneTalk 31, phoneTalkLeft 31, poseArmOnHead 31, '
          'poseArmOnHeadMirror 31, poseHandInHair 31, '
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
          'ledgeShimmyRight 36, lookout 36, phoneHangUp 36, '
          'phoneHangUpLeft 36, phoneListen 36, phoneListenLeft 36, '
          'phonePickUp 36, phonePickUpLeft 36, phoneTalk 36, '
          'phoneTalkLeft 36, poseHandInHair 36, poseHandInHairMirror 36, '
          'poseLookout 36, poseLookoutMirror 36, swordCut 36, wallClimb 36, '
          'ledgeShimmyLeft 35, cough 34, binocularsLook 32, dramaNails 31, '
          'sweep 31, emoBoredom 30, emoFlirtyWink 30, emoTerror 30, '
          'poseHandsBehindHead 30, ledgeClimbUp 26, wipeGlass 26',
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
          'fall 34, gestSalute 34, ledgeDrop 34, phoneHangUp 34, '
          'phoneHangUpLeft 34, phoneListen 34, phoneListenLeft 34, '
          'phonePickUp 34, phonePickUpLeft 34, phoneTalk 34, '
          'phoneTalkLeft 34, poseHandInHair 34, poseHandInHairMirror 34, '
          'swagShades 34, sweep 34, clubCheer 30, emoNervousLaugh 27, '
          'emoConfusion 26',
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
          'emoTease 36, ledgeDrop 36, phoneHangUp 36, phoneHangUpLeft 36, '
          'phoneListen 36, phoneListenLeft 36, phonePickUp 36, '
          'phonePickUpLeft 36, phoneTalk 36, phoneTalkLeft 36, '
          'poseHandInHair 36, poseHandInHairMirror 36, ropeClimb 36, '
          'sleep 36, sweep 36, swordCut 36, swagShades 33, fall 31, '
          'wallClimb 28, clubCheer 27',
      'yellow hairInBody':
          'ropeClimb 38, poseArmOnHead 32, poseArmOnHeadMirror 28, '
          'swordCut 28',
      'yellow wornUnderFloor': 'fallDiveOver 52',
    },
  },
  'low_hat_top_goggles': {
    'female': {
      'red armInWorn': 'poseArmOnHead 68, poseArmOnHeadMirror 68, emoPanic 66',
      'yellow armInWorn':
          'poseHandInHair 57, poseHandInHairMirror 56, poseLookout 47, '
          'poseLookoutMirror 47, emoCrying 46, emoJoyTears 46, '
          'emoSleepiness 46, dramaHideFace 45, emoGrief 45, emoShame 45, '
          'emoConfusion 43, emoNervousLaugh 42, emoBoredom 41, '
          'emoFlirtyWink 41, emoTerror 41, poseHandsBehindHead 41, '
          'standScratchHead 40, emoDizzy 39, emoFrustration 39, emoTease 35, '
          'wipeBrow 32, poseWallLean 27, poseWallLeanMirror 27, fall 26',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 98, poseArmOnHeadMirror 98, standScratchHead 91, '
          'poseHandInHair 88, poseHandInHairMirror 88, emoConfusion 80, '
          'emoNervousLaugh 76, emoBoredom 73, emoFlirtyWink 73, '
          'emoTerror 73, poseHandsBehindHead 73, emoPanic 72',
      'red wornUnderFloor': 'fallWornOut 68',
      'yellow armInWorn':
          'emoDizzy 54, emoFrustration 54, sleep 52, fall 43, '
          'poseWallLean 39, poseWallLeanMirror 39, ledgeDrop 38, '
          'poseLookout 38, poseLookoutMirror 38, wipeBrow 36, lookout 30',
      'yellow hairInBody':
          'poseArmOnHead 40, poseArmOnHeadMirror 40, fall 32, ledgeDrop 30',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'stackKnockedOver 58, fallBackSplash 57, fallThrownBack 56, '
          'getUp 52, fallDespair 46, fallFaceFirst 46, koLying 46, '
          'fallCollapse 44, lie 43, fallBellySlide 38, ko 26',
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
  'low_hat_towel': {
    'female': {
      'red armInWorn': 'standScratchHead 77',
      'yellow armInWorn':
          'emoNervousLaugh 59, emoConfusion 58, emoBoredom 57, '
          'emoFlirtyWink 57, emoTerror 57, poseHandsBehindHead 57, '
          'poseArmOnHead 48, poseArmOnHeadMirror 48, emoCrying 44, '
          'dramaHideFace 40, emoGrief 40, emoShame 40, emoSleepiness 40, '
          'emoJoyTears 39, emoPanic 39, emoTease 36, poseLookoutMirror 35, '
          'poseHandInHairMirror 34, poseLookout 34, emoDizzy 33, '
          'emoFrustration 30, poseHandInHair 30, wipeBrow 29',
    },
    'male': {
      'red armInWorn':
          'poseArmOnHead 114, poseArmOnHeadMirror 114, standScratchHead 100, '
          'emoConfusion 96, emoNervousLaugh 94, emoBoredom 91, '
          'emoFlirtyWink 91, emoTerror 91, poseHandsBehindHead 91, '
          'poseHandInHair 89, poseHandInHairMirror 85, emoPanic 83',
      'yellow armInWorn':
          'sleep 58, emoDizzy 38, emoFrustration 35, emoSleepiness 29, '
          'poseLookout 28, poseLookoutMirror 28, emoCrying 26, emoJoyTears 26',
      'yellow hairInBody': 'poseArmOnHead 37, poseArmOnHeadMirror 37',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor': 'fallWornOut 35',
    },
  },
  'low_hat_tricorn': {
    'female': {
      'yellow armInWorn':
          'emoBoredom 44, emoFlirtyWink 44, emoJoyTears 44, '
          'emoNervousLaugh 44, emoSleepiness 44, emoTerror 44, '
          'poseHandsBehindHead 44, emoConfusion 43, emoCrying 43, '
          'poseHandInHair 43, emoPanic 42, poseArmOnHead 42, emoDizzy 40, '
          'emoFrustration 40, standScratchHead 38, dramaHideFace 37, '
          'emoGrief 36, emoShame 36, wipeBrow 35, emoTease 33, '
          'poseArmOnHeadMirror 33, poseHandInHairMirror 33, '
          'poseWallLeanMirror 33, fall 28, ledgeDrop 28, poseLookoutMirror 28',
      'yellow hairInBody': 'ledgeDrop 27, poseArmOnHead 26',
      'yellow wornUnderFloor': 'fallFaceFirst 52, fallBellySlide 32',
    },
    'male': {
      'red armInWorn':
          'emoBoredom 62, emoConfusion 62, emoFlirtyWink 62, '
          'emoNervousLaugh 62, emoTerror 62, poseArmOnHead 62, '
          'poseArmOnHeadMirror 62, poseHandsBehindHead 62, '
          'standScratchHead 62',
      'red wornUnderFloor':
          'fallFaceFirst 75, fallBellySlide 63, fallDespair 62',
      'yellow armInWorn':
          'poseHandInHair 60, poseHandInHairMirror 60, emoPanic 59, '
          'sleep 50, emoDizzy 43, emoFrustration 43, ledgeDrop 42, fall 41, '
          'lookout 37, poseLookout 37, poseLookoutMirror 37, '
          'poseWallLean 37, poseWallLeanMirror 37, wipeBrow 37',
      'yellow hairInBody':
          'poseArmOnHead 41, poseArmOnHeadMirror 40, fall 38, ledgeDrop 36',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor':
          'fallWornOut 60, fallCollapse 57, fallBackSplash 44, '
          'fallThrownBack 44, stackKnockedOver 44, koLying 33',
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
  'low_hat_turban': {
    'female': {
      'red armInWorn': 'standScratchHead 85',
      'yellow armInWorn':
          'emoConfusion 48, emoNervousLaugh 47, emoBoredom 46, '
          'emoFlirtyWink 46, emoTerror 46, poseHandsBehindHead 46, '
          'dramaHideFace 37, emoCrying 37, emoGrief 37, emoJoyTears 37, '
          'emoShame 37, emoSleepiness 37, emoTease 37, poseArmOnHead 37, '
          'poseArmOnHeadMirror 37, wipeBrow 37, emoPanic 34, emoDizzy 33, '
          'emoFrustration 33',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 90, emoConfusion 66, emoNervousLaugh 63, '
          'poseArmOnHead 62, poseArmOnHeadMirror 62, emoBoredom 61, '
          'emoFlirtyWink 61, emoTerror 61, poseHandsBehindHead 61',
      'yellow armInWorn':
          'sleep 58, poseHandInHair 53, emoPanic 51, '
          'poseHandInHairMirror 47, dogeza 35, emoCrying 35, emoJoyTears 35, '
          'emoSleepiness 35, emoTease 35, wipeBrow 35, dramaHideFace 27, '
          'emoGrief 27, emoShame 27',
      'yellow hairInBody': 'poseArmOnHeadMirror 37, poseArmOnHead 36',
    },
  },
  'low_hat_western': {
    'female': {
      'yellow armInWorn':
          'emoPanic 54, poseArmOnHead 54, poseArmOnHeadMirror 54, '
          'poseHandInHair 48, emoCrying 34, dramaHideFace 33, emoGrief 33, '
          'emoJoyTears 33, emoShame 33, emoSleepiness 33, '
          'poseHandInHairMirror 33, emoTease 32, fall 32, ledgeDrop 32, '
          'standScratchHead 32, wipeBrow 32, emoBoredom 30, emoConfusion 30, '
          'emoFlirtyWink 30, emoTerror 30, poseHandsBehindHead 30, '
          'emoNervousLaugh 29, poseLookout 26, poseLookoutMirror 26',
      'yellow hairInBody':
          'poseArmOnHeadMirror 29, fall 28, poseArmOnHead 27, ledgeDrop 26',
      'yellow wornUnderFloor':
          'fallFaceFirst 42, fallCollapse 37, fallDespair 36, '
          'fallBellySlide 32',
    },
    'male': {
      'red armInWorn':
          'standScratchHead 74, poseArmOnHead 73, poseArmOnHeadMirror 73, '
          'poseHandInHair 71, poseHandInHairMirror 68, emoBoredom 65, '
          'emoConfusion 65, emoFlirtyWink 65, emoNervousLaugh 65, '
          'emoPanic 65, emoTerror 65, poseHandsBehindHead 65',
      'red wornUnderFloor':
          'fallWornOut 96, fallBackSplash 87, fallThrownBack 87, '
          'stackKnockedOver 86, fallDespair 80, fallFaceFirst 80, getUp 80, '
          'koLying 79, fallCollapse 78, fallBellySlide 73, lie 72',
      'yellow armInWorn':
          'sleep 40, emoDizzy 39, emoFrustration 39, fall 39, wipeBrow 39, '
          'emoCrying 36, emoJoyTears 36, emoSleepiness 36, dramaHideFace 33, '
          'emoGrief 33, emoShame 33, poseLookout 31, poseLookoutMirror 31',
      'yellow hairInBody':
          'fall 39, ledgeDrop 39, poseArmOnHead 38, poseArmOnHeadMirror 38, '
          'swordCut 37, clapHigh 34, clubCheer 31, victoryClap 29, '
          'ropeClimb 28, wallKickLeft 26, wallKickRight 26',
      'yellow handInHand': 'dramaHideFace 28, emoCrying 28',
      'yellow wornUnderFloor': 'ko 59, revive 45',
    },
  },
  'low_hoodie_sleeveless': {
    'female': {
      'yellow handInHand':
          'emoContempt 28, emoHollowDread 28, emoUnimpressed 28, '
          'leanWall 28, poseArmsFolded 28, poseArmsFoldedMirror 28',
    },
    'male': {
      'yellow handInHand': 'poseArmsFoldedMirror 31',
      'yellow hemInLeg': 'limitOverdrive 28, kickHighRound 26',
    },
  },
  'low_hoodie_spine': {
    'female': {'yellow armInTrunk': 'swimOut 32, ledgeQuickUp 29'},
    'male': {
      'yellow armInTrunk':
          'swimOut 45, ledgeQuickUp 44, ledgeJumpUp 35, ledgeJumpUpRun 29, '
          'robot 29, lie 27',
      'yellow hemInLeg':
          'kickHighRound 34, wallClimb 34, hatchIn 28, limitOverdrive 28, '
          'ledgeClimbUp 27',
    },
  },
  'low_hoodie_velvet': {
    'female': {},
    'male': {
      'yellow handInHand': 'poseArmsFolded 29',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_jacket_blazer': {
    'female': {
      'yellow armInTrunk': 'swimOut 40, ledgeQuickUp 36, ledgeJumpUp 28',
      'yellow handInHand': 'poseArmsFolded 28',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 29, ledgeQuickUp 27',
      'yellow handInHand': 'poseArmsFolded 33',
      'yellow hemInLeg':
          'kickHighRound 40, limitOverdrive 28, wallClimb 28, '
          'ledgeClimbUp 26, poseSitBack 26',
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
  'low_jacket_checker': {
    'female': {'yellow armInTrunk': 'swimOut 28'},
    'male': {
      'yellow armInHead': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow armInTrunk': 'swimOut 39, ledgeQuickUp 38, ledgeJumpUp 30',
      'yellow handInHand': 'standCrossedRock 32',
      'yellow hemInLeg': 'fallCollapse 27',
    },
  },
  'low_jacket_crop_blocks': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk': 'swimOut 36, ledgeQuickUp 32',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 44, ledgeQuickUp 36, robot 34, lie 32, ledgeJumpUp 27',
    },
  },
  'low_jacket_field_big': {
    'female': {
      'red armInTrunk': 'swimOut 65',
      'yellow armInHead':
          'poseArmOnHead 51, poseArmOnHeadMirror 51, ledgeDrop 26',
      'yellow armInLeg': 'swimOut 32',
      'yellow armInTrunk':
          'ledgeQuickUp 59, ledgeJumpUp 58, lie 56, ledgeJumpUpRun 55, '
          'robot 52, dead 46, ledgeQuickUpRun 46, ropeClimb 43, pushUp 27',
      'yellow handInHand':
          'energyHold 42, energyRecoil 41, mixReach 41, energyFire 39, '
          'ropeClimb 38, standArmsCrossed 34, standCrossedRock 27',
      'yellow hemInLeg': 'groundPoundStart 26',
      'yellow sleeveInHead': 'dead 58',
    },
    'male': {
      'red armInTrunk':
          'swimOut 82, ledgeQuickUp 73, ledgeJumpUp 72, lie 70, '
          'ledgeJumpUpRun 67, robot 66, ledgeQuickUpRun 63',
      'yellow armInHead':
          'poseArmOnHead 48, poseArmOnHeadMirror 48, ledgeDrop 33',
      'yellow armInLeg': 'swimOut 39',
      'yellow armInTrunk':
          'dead 54, ropeClimb 46, pushUp 39, wallClimb 37, benchUp 35',
      'yellow handInHand':
          'ropeClimb 47, energyHold 42, energyFire 41, energyRecoil 41, '
          'stance 31, mixReach 27, standCrossedRock 26',
      'yellow hemInLeg':
          'repairCrouch 34, kneelChildTalk 33, wallClimb 33, partyCrawl 31, '
          'poseSitBack 30, kickHighRound 26, limitOverdrive 26',
    },
  },
  'low_jacket_fitted': {
    'female': {'yellow handInHand': 'poseHemKickMirror 27'},
    'male': {
      'yellow handInHand': 'standCrossedRock 35, standArmsCrossed 29',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_jacket_flowers': {
    'female': {},
    'male': {
      'yellow handInHand': 'poseArmsFolded 36',
      'yellow hemInLeg': 'limitOverdrive 26',
    },
  },
  'low_jacket_fur': {
    'female': {
      'red armInTrunk': 'swimOut 70',
      'yellow armInHead': 'poseArmOnHead 42, poseArmOnHeadMirror 40',
      'yellow armInTrunk':
          'robot 60, ledgeQuickUp 59, ledgeJumpUp 57, lie 55, '
          'ledgeJumpUpRun 49, ledgeQuickUpRun 40, dead 38, ropeClimb 29',
      'yellow handInHand': 'energyFire 33',
      'yellow hemInLeg':
          'kneelChildTalk 37, dogeza 34, shortSpinDrop 31, kneelChildUp 30, '
          'kneelToChild 30, sit 30, crawl 28, groundPoundLand 27, '
          'kickSideDouble 27, emoSulk 26, ladderClimb 26',
      'yellow sleeveInHead': 'dead 29',
    },
    'male': {
      'red armInTrunk':
          'swimOut 81, ledgeQuickUp 72, ledgeJumpUp 71, lie 69, robot 65',
      'yellow armInHead': 'poseArmOnHead 43, poseArmOnHeadMirror 43',
      'yellow armInLeg': 'swimOut 32',
      'yellow armInTrunk':
          'ledgeJumpUpRun 59, ledgeQuickUpRun 51, dead 49, ropeClimb 38, '
          'pushUp 37, wallClimb 26',
      'yellow handInHand':
          'energyFire 42, energyHold 37, ropeClimb 27, standArmsCrossed 26',
      'yellow hemInLeg':
          'dramaCartwheel 51, kneelChildTalk 44, kickSideDouble 42, '
          'kickHighRound 39, wallClimb 39, shortDropBounce 32, '
          'repairCrouch 28, limitOverdrive 26, poseSitBack 26',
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
  'low_jacket_leopard_lapels': {
    'female': {
      'yellow handInHand':
          'poseArmsFolded 31, emoContempt 30, emoUnimpressed 30, '
          'emoStrainPucker 29, poseHemKick 27',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 29, ledgeQuickUp 28',
      'yellow handInHand': 'poseArmsFolded 33',
      'yellow hemInLeg': 'limitOverdrive 26',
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
  'low_jacket_studded': {
    'female': {'yellow armInTrunk': 'swimOut 26'},
    'male': {
      'yellow armInTrunk': 'swimOut 39, ledgeQuickUp 38, ledgeJumpUp 30',
      'yellow handInHand': 'standCrossedRock 42',
      'yellow hemInLeg': 'wallClimb 35, kneelChildTalk 33, limitOverdrive 26',
    },
  },
  'low_jacket_suit_bare': {
    'female': {
      'yellow armInTrunk':
          'swimOut 48, ledgeQuickUp 45, ledgeJumpUp 38, robot 33, lie 31',
      'yellow handInHand': 'standArmsCrossed 30',
      'yellow hemInLeg': 'wallClimb 26',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 36, ledgeQuickUp 35, ledgeJumpUp 27',
      'yellow hemInLeg': 'wallClimb 28',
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
  'low_jacket_tweed': {
    'female': {
      'yellow handInHand':
          'emoContempt 27, emoHollowDread 27, emoUnimpressed 27, '
          'poseArmsFolded 27, poseArmsFoldedMirror 27',
    },
    'male': {
      'yellow handInHand': 'standCrossedRock 33',
      'yellow hemInLeg': 'fallCollapse 27',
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
  'low_jeans_bone_hand': {'female': {}, 'male': {}},
  'low_jeans_cutout': {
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
  'low_jeans_stars_over': {
    'female': {},
    'male': {'yellow hemInLeg': 'shortDropBounce 26'},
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
  'low_joggers_camo_piped': {
    'female': {},
    'male': {'yellow hemInLeg': 'kneelChildTalk 26, shortDropBounce 26'},
  },
  'low_joggers_number': {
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
  'low_jumper_brush': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk': 'swimOut 39, ledgeQuickUp 35, ledgeJumpUp 26',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 52, ledgeQuickUp 51, ledgeJumpUp 43, robot 36, lie 35, '
          'ledgeJumpUpRun 31',
      'yellow hemInLeg':
          'wallClimb 39, kickHighRound 30, limitOverdrive 28, hatchIn 27, '
          'repairCrouch 27',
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
  'low_jumper_fluffy_crop': {
    'female': {
      'yellow handInHand':
          'emoContempt 42, emoHollowDread 42, emoUnimpressed 42, '
          'leanWall 42, poseArmsFolded 42, poseArmsFoldedMirror 42, '
          'emoContentment 26, emoShyness 26, emoStrainPucker 26, '
          'eshakuFolded 26, keireiFolded 26, poseHandsFront 26, '
          'poseHemKick 26, saikeireiFolded 26',
    },
    'male': {'yellow handInHand': 'standArmsCrossed 28'},
  },
  'low_jumper_open_vee': {
    'female': {'yellow hemInLeg': 'wallClimb 26'},
    'male': {
      'yellow armInTrunk': 'swimOut 36, ledgeQuickUp 35, ledgeJumpUp 26',
      'yellow hemInLeg':
          'wallClimb 35, ledgeClimbUp 29, kickHighRound 28, '
          'limitOverdrive 28, shortDropBounce 27, partyCrawl 26',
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
  'low_jumper_squares': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 46, ledgeQuickUp 41, ledgeJumpUp 33, ledgeJumpUpRun 29, '
          'lie 28, robot 28',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 59, ledgeQuickUp 57, ledgeJumpUp 49, robot 42, lie 41, '
          'ledgeJumpUpRun 29',
      'yellow hemInLeg':
          'wallClimb 48, kickHighRound 40, kneelChildTalk 40, '
          'dramaCartwheel 39, kickSideDouble 34, shortDropBounce 30, '
          'repairCrouch 29, limitOverdrive 28',
    },
  },
  'low_knit_arch': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow handInHand':
          'emoShyness 34, eshakuFolded 34, saikeireiFolded 30, '
          'emoContentment 29, keireiFolded 29',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow handInHand': 'standCrossedRock 36, standArmsCrossed 35',
    },
  },
  'low_knit_arch_laced': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow handInHand':
          'emoStrainPucker 37, keireiFolded 37, poseHandsFront 37',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 27',
      'yellow handInHand': 'standCrossedRock 29, standArmsCrossed 27',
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
  'low_long_harness_cross': {
    'female': {},
    'male': {
      'yellow handInHand':
          'standCrossedRock 31, standArmsCrossed 30, poseArmsFoldedMirror 26',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_neck_bow_tie': {'female': {}, 'male': {}},
  'low_neck_bow_tie_dots': {'female': {}, 'male': {}},
  'low_neck_chain_heap': {
    'female': {
      'yellow bagInBody': 'sadKneel 49',
      'yellow bagInLeg': 'kickLowFlurry 27',
    },
    'male': {
      'yellow bagInBody': 'sadKneel 30',
      'yellow bagInLeg': 'kickLowFlurry 27',
    },
  },
  'low_neck_daisy': {
    'female': {},
    'male': {
      'yellow hairInBody': 'pushUp 35, riverBow 30, crawl 29, sadKneel 29',
    },
  },
  'low_neck_key': {
    'female': {},
    'male': {
      'yellow hairInBody': 'pushUp 35, riverBow 30, crawl 29, sadKneel 28',
    },
  },
  'low_neck_orchid_choker': {'female': {}, 'male': {}},
  'low_neck_padlock': {'female': {}, 'male': {}},
  'low_neck_ring_collar': {
    'female': {},
    'male': {'yellow hairInBody': 'pushUp 32, riverBow 27'},
  },
  'low_neck_spiked_collar': {
    'female': {},
    'male': {
      'yellow hairInBody': 'pushUp 31, riverBow 28, crawl 26, sadKneel 26',
    },
  },
  'low_neck_studded_choker': {
    'female': {},
    'male': {'yellow hairInBody': 'pushUp 32, riverBow 27'},
  },
  'low_neck_tie': {
    'female': {
      'yellow bagInLeg':
          'oldSchoolShake 46, kickPunt 36, fieldKnees 34, kickFront 26',
    },
    'male': {
      'yellow bagInLeg': 'kickPunt 36, oldSchoolShake 34, fieldKnees 30',
    },
  },
  'low_neck_tie_dots': {
    'female': {
      'yellow bagInLeg':
          'oldSchoolShake 46, kickPunt 36, fieldKnees 34, kickFront 26',
    },
    'male': {
      'yellow bagInLeg': 'kickPunt 36, oldSchoolShake 34, fieldKnees 30',
    },
  },
  'low_neck_tie_striped': {
    'female': {
      'yellow bagInLeg':
          'oldSchoolShake 46, kickPunt 36, fieldKnees 34, kickFront 26',
    },
    'male': {
      'yellow bagInLeg': 'kickPunt 36, oldSchoolShake 34, fieldKnees 30',
    },
  },
  'low_parka_check': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 28, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 45, ledgeQuickUp 40, ledgeJumpUp 32, ledgeQuickUpRun 30, '
          'ledgeJumpUpRun 27, robot 27, lie 26',
      'yellow hemInLeg': 'emoSulk 35, wallClimb 30',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 58, ledgeQuickUp 57, ledgeJumpUp 48, lie 40, robot 39, '
          'ledgeJumpUpRun 26',
      'yellow hemInLeg':
          'kickHighRound 41, wallClimb 39, shortDropBounce 35, '
          'kickSideDouble 33, limitOverdrive 26',
    },
  },
  'low_polo_crop': {
    'female': {},
    'male': {'yellow handInHand': 'standCrossedRock 27, standArmsCrossed 26'},
  },
  'low_poncho_cable': {
    'female': {
      'red armInHead': 'fall 72, ledgeDrop 62',
      'red armInLeg':
          'doubleJump 82, swimOut 72, ledgeClimbUp 67, shortSpinDrop 62',
      'red handInHand': 'standArmsCrossed 61, standCrossedRock 61',
      'red sleeveInHead': 'dead 82, fall 63',
      'yellow armInHead': 'clubCheer 41, ropeClimb 40, swordCut 34',
      'yellow armInLeg':
          'kickHighRound 59, standUp 59, sit 58, boxPickUp 48, '
          'boxPutDown 47, repairCrouch 45, fallCurlUp 42, pushUp 42, '
          'shortWideRock 41, partyCrawl 36, groundPoundStart 33, minePlace 32',
      'yellow handInHand': 'stance 35',
      'yellow hemInLeg':
          'dramaCartwheel 33, groundPoundLand 32, doubleJump 30, emoSulk 30, '
          'wallKickLeft 28, wallClimb 27',
      'yellow sleeveInHead':
          'ropeClimb 58, ledgeDrop 52, swordCut 50, clubCheer 47, '
          'poseArmOnHead 35, poseArmOnHeadMirror 35, energyFinger 30, '
          'chainClubB 29',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 62',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'emoShock 87, stance 62',
      'red sleeveInHead': 'ropeClimb 63',
      'yellow armInHead':
          'clubCheer 47, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'standCrossedRock 31, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 48, poseArmOnHead 45, poseArmOnHeadMirror 45, '
          'swordCut 41, clubCheer 37, chainClubB 31, swordStance 28, '
          'energyFinger 26',
    },
  },
  'low_poncho_clear': {
    'female': {
      'red armInHead': 'fall 72, ledgeDrop 62',
      'red armInLeg':
          'doubleJump 82, swimOut 72, ledgeClimbUp 67, shortSpinDrop 62',
      'red handInHand': 'standArmsCrossed 61, standCrossedRock 61',
      'red sleeveInHead': 'dead 82, fall 63',
      'yellow armInHead': 'clubCheer 41, ropeClimb 40, swordCut 34',
      'yellow armInLeg':
          'kickHighRound 59, standUp 59, sit 58, boxPickUp 48, '
          'boxPutDown 47, repairCrouch 45, fallCurlUp 42, pushUp 42, '
          'shortWideRock 41, partyCrawl 36, groundPoundStart 33, minePlace 32',
      'yellow armInTrunk': 'sweep 27',
      'yellow handInHand': 'stance 35',
      'yellow hemInLeg':
          'dramaCartwheel 33, groundPoundLand 32, doubleJump 30, emoSulk 30, '
          'wallKickLeft 28, wallClimb 27',
      'yellow sleeveInHead':
          'ropeClimb 58, ledgeDrop 52, swordCut 50, clubCheer 47, '
          'poseArmOnHead 35, poseArmOnHeadMirror 35, chainClubB 29',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 62',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'emoShock 62, stance 62',
      'red sleeveInHead': 'ropeClimb 63',
      'yellow armInHead':
          'clubCheer 47, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'standCrossedRock 31, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 48, poseArmOnHead 45, poseArmOnHeadMirror 45, '
          'swordCut 41, clubCheer 37, chainClubB 31, swordStance 28, '
          'energyFinger 27',
    },
  },
  'low_poncho_fringe': {
    'female': {
      'red armInHead': 'fall 72, ledgeDrop 63',
      'red armInLeg':
          'doubleJump 82, swimOut 72, ledgeClimbUp 67, shortSpinDrop 62',
      'red sleeveInHead': 'dead 68, fall 63',
      'yellow armInHead': 'ropeClimb 40, clubCheer 34, swordCut 34',
      'yellow armInLeg':
          'kickHighRound 59, standUp 59, sit 58, boxPickUp 48, '
          'boxPutDown 47, repairCrouch 45, fallCurlUp 42, pushUp 42, '
          'shortWideRock 41, partyCrawl 36, groundPoundStart 33, minePlace 32',
      'yellow handInHand':
          'standArmsCrossed 56, standCrossedRock 54, emoShock 36, stance 35',
      'yellow hemInLeg':
          'dramaCartwheel 33, groundPoundLand 32, doubleJump 30, emoSulk 30, '
          'wallClimb 28, wallKickLeft 28',
      'yellow sleeveInHead':
          'ropeClimb 59, ledgeDrop 49, clubCheer 47, swordCut 43, '
          'poseArmOnHead 35, poseArmOnHeadMirror 35, chainClubB 28',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 63',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'stance 62',
      'red sleeveInHead': 'ropeClimb 65',
      'yellow armInHead':
          'clubCheer 48, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'emoShock 37, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 46, clubCheer 45, poseArmOnHead 42, '
          'poseArmOnHeadMirror 42, swordCut 39, chainClubB 31, '
          'swordStance 28, energyFinger 27',
    },
  },
  'low_poncho_rain': {
    'female': {
      'red armInHead': 'fall 72, ledgeDrop 62',
      'red armInLeg':
          'doubleJump 82, swimOut 72, ledgeClimbUp 67, shortSpinDrop 62',
      'red handInHand': 'standArmsCrossed 61, standCrossedRock 61',
      'red sleeveInHead': 'dead 82, fall 63',
      'yellow armInHead': 'clubCheer 41, ropeClimb 40, swordCut 34',
      'yellow armInLeg':
          'kickHighRound 59, standUp 59, sit 58, boxPickUp 48, '
          'boxPutDown 47, repairCrouch 45, fallCurlUp 42, pushUp 42, '
          'shortWideRock 41, partyCrawl 36, groundPoundStart 33, minePlace 32',
      'yellow armInTrunk': 'sweep 27',
      'yellow handInHand': 'stance 35',
      'yellow hemInLeg':
          'dramaCartwheel 33, groundPoundLand 32, doubleJump 30, emoSulk 30, '
          'wallKickLeft 28, wallClimb 27',
      'yellow sleeveInHead':
          'ropeClimb 58, ledgeDrop 52, swordCut 50, clubCheer 47, '
          'poseArmOnHead 35, poseArmOnHeadMirror 35, chainClubB 29',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 62',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'emoShock 62, stance 62',
      'red sleeveInHead': 'ropeClimb 63',
      'yellow armInHead':
          'clubCheer 47, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'standCrossedRock 31, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 48, poseArmOnHead 45, poseArmOnHeadMirror 45, '
          'swordCut 41, clubCheer 37, chainClubB 31, swordStance 28, '
          'energyFinger 27',
    },
  },
  'low_poncho_shards': {
    'female': {
      'red armInHead': 'fall 72, ledgeDrop 62',
      'red armInLeg':
          'doubleJump 82, swimOut 72, ledgeClimbUp 67, shortSpinDrop 62',
      'red handInHand': 'standArmsCrossed 61, standCrossedRock 61',
      'red sleeveInHead': 'dead 82, fall 63',
      'yellow armInHead': 'clubCheer 41, ropeClimb 40, swordCut 34',
      'yellow armInLeg':
          'kickHighRound 59, standUp 59, sit 58, boxPickUp 48, '
          'boxPutDown 47, repairCrouch 45, fallCurlUp 42, pushUp 42, '
          'shortWideRock 41, partyCrawl 36, groundPoundStart 33, minePlace 32',
      'yellow armInTrunk': 'sweep 27',
      'yellow handInHand': 'stance 35',
      'yellow hemInLeg':
          'dramaCartwheel 33, groundPoundLand 32, doubleJump 30, emoSulk 30, '
          'wallKickLeft 28, wallClimb 27',
      'yellow sleeveInHead':
          'ropeClimb 58, ledgeDrop 52, swordCut 50, clubCheer 47, '
          'poseArmOnHead 35, poseArmOnHeadMirror 35, chainClubB 29',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 62',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'emoShock 62, stance 62',
      'red sleeveInHead': 'ropeClimb 63',
      'yellow armInHead':
          'clubCheer 47, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'standCrossedRock 31, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 48, poseArmOnHead 45, poseArmOnHeadMirror 45, '
          'swordCut 41, clubCheer 37, chainClubB 31, swordStance 28, '
          'energyFinger 27',
    },
  },
  'low_poncho_woven': {
    'female': {
      'red armInHead': 'fall 72, ledgeDrop 63',
      'red armInLeg':
          'doubleJump 82, swimOut 72, ledgeClimbUp 67, shortSpinDrop 62',
      'red sleeveInHead': 'dead 68, fall 63',
      'yellow armInHead': 'ropeClimb 40, clubCheer 34, swordCut 34',
      'yellow armInLeg':
          'kickHighRound 59, standUp 59, sit 58, boxPickUp 48, '
          'boxPutDown 47, repairCrouch 45, fallCurlUp 42, pushUp 42, '
          'shortWideRock 41, partyCrawl 36, groundPoundStart 33, minePlace 32',
      'yellow handInHand':
          'standArmsCrossed 56, standCrossedRock 54, emoShock 36, stance 35',
      'yellow hemInLeg':
          'dramaCartwheel 33, groundPoundLand 32, doubleJump 30, emoSulk 30, '
          'wallClimb 28, wallKickLeft 28',
      'yellow sleeveInHead':
          'ropeClimb 59, ledgeDrop 49, clubCheer 47, swordCut 43, '
          'poseArmOnHead 35, poseArmOnHeadMirror 35, chainClubB 28',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 63',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'stance 62',
      'red sleeveInHead': 'ropeClimb 65',
      'yellow armInHead':
          'clubCheer 48, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'emoShock 37, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 46, clubCheer 45, poseArmOnHead 42, '
          'poseArmOnHeadMirror 42, swordCut 39, chainClubB 31, '
          'swordStance 28, energyFinger 27',
    },
  },
  'low_pyjama_clouds': {
    'female': {},
    'male': {'yellow hemInLeg': 'kneelChildTalk 26, shortDropBounce 26'},
  },
  'low_pyjama_doodle': {
    'female': {
      'yellow handInHand': 'poseHemKickMirror 35, emoShyness 28',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInLeg': 'saikeireiFolded 28',
      'yellow handInHand': 'poseArmsFolded 28',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 32, repairCrouch 31, '
          'limitOverdrive 28, ledgeClimbUp 27, hatchIn 26, partyCrawl 26',
    },
  },
  'low_pyjama_dots': {
    'female': {
      'yellow handInHand': 'poseHemKickMirror 35, emoShyness 28',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInLeg': 'saikeireiFolded 28',
      'yellow handInHand': 'poseArmsFolded 28',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 32, repairCrouch 31, '
          'limitOverdrive 28, ledgeClimbUp 27, hatchIn 26, partyCrawl 26',
    },
  },
  'low_pyjama_fish_trousers': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
    },
  },
  'low_pyjama_floral': {
    'female': {
      'yellow armInTrunk': 'swimOut 30, ledgeQuickUp 26',
      'yellow hemInLeg': 'wallClimb 35',
    },
    'male': {
      'yellow armInTrunk':
          'swimOut 43, ledgeQuickUp 42, ledgeJumpUp 33, robot 27',
      'yellow hemInLeg':
          'wallClimb 45, kickHighRound 33, repairCrouch 29, hatchIn 28, '
          'limitOverdrive 28, ledgeClimbUp 27, partyCrawl 27',
    },
  },
  'low_pyjama_flower_trousers': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
    },
  },
  'low_pyjama_piped': {
    'female': {
      'yellow armInTrunk': 'swimOut 30, ledgeQuickUp 26',
      'yellow hemInLeg': 'wallClimb 35',
    },
    'male': {
      'yellow armInTrunk':
          'swimOut 43, ledgeQuickUp 42, ledgeJumpUp 33, robot 27',
      'yellow hemInLeg':
          'wallClimb 45, kickHighRound 33, repairCrouch 29, hatchIn 28, '
          'limitOverdrive 28, ledgeClimbUp 27, partyCrawl 27',
    },
  },
  'low_pyjama_plaid': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
    },
  },
  'low_pyjama_satin': {
    'female': {},
    'male': {'yellow hemInLeg': 'kneelChildTalk 26, shortDropBounce 26'},
  },
  'low_pyjama_shorts_doodle': {'female': {}, 'male': {}},
  'low_pyjama_shorts_dots': {'female': {}, 'male': {}},
  'low_pyjama_shorts_plaid': {'female': {}, 'male': {}},
  'low_pyjama_shorts_stripe': {'female': {}, 'male': {}},
  'low_pyjama_stripe_trousers': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
    },
  },
  'low_pyjama_striped': {
    'female': {
      'yellow armInTrunk': 'swimOut 34, ledgeQuickUp 30',
      'yellow hemInLeg': 'wallClimb 32',
    },
    'male': {
      'yellow armInTrunk':
          'ledgeQuickUp 47, swimOut 47, ledgeJumpUp 38, robot 32, lie 30',
      'yellow hemInLeg':
          'kickHighRound 42, wallClimb 41, kickSideDouble 34, '
          'repairCrouch 34, limitOverdrive 28, partyCrawl 27',
    },
  },
  'low_rain_anorak': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 29',
      'yellow armInTrunk':
          'swimOut 50, ledgeQuickUp 46, ledgeJumpUp 38, robot 33, lie 32, '
          'ledgeJumpUpRun 31',
      'yellow handInHand': 'energyHold 26',
      'yellow hemInLeg': 'emoSulk 35, shortDropBounce 28, wallClimb 27',
    },
    'male': {
      'red armInTrunk': 'swimOut 62, ledgeQuickUp 61',
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 29',
      'yellow armInTrunk':
          'ledgeJumpUp 52, robot 45, lie 44, ledgeJumpUpRun 32',
      'yellow handInHand': 'energyHold 27, ropeClimb 27, energyFire 26',
      'yellow hemInLeg':
          'wallClimb 52, dramaCartwheel 49, kickHighRound 41, '
          'kneelChildTalk 39, kickSideDouble 34, shortDropBounce 33, '
          'emoSulk 31, limitOverdrive 28, repairCrouch 28, boxPickUp 27, '
          'boxPutDown 27, ledgeClimbUp 27, kickSpinHigh 26',
    },
  },
  'low_rain_banded': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk': 'swimOut 39, ledgeQuickUp 34, ledgeJumpUp 26',
      'yellow hemInLeg': 'wallClimb 29',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 52, ledgeQuickUp 51, ledgeJumpUp 42, robot 35, lie 34',
      'yellow hemInLeg':
          'wallClimb 40, kickHighRound 38, shortDropBounce 34, '
          'kneelChildTalk 33, repairCrouch 32, hatchIn 30, '
          'kickSideDouble 30, limitOverdrive 28, partyCrawl 28',
    },
  },
  'low_rain_classic': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 28, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 45, ledgeQuickUp 40, ledgeJumpUp 32, ledgeJumpUpRun 30, '
          'robot 27, lie 26',
      'yellow hemInLeg': 'wallClimb 33, emoSulk 32, kickSideDouble 30',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 58, ledgeQuickUp 57, ledgeJumpUp 48, robot 42, lie 40, '
          'ledgeJumpUpRun 26',
      'yellow hemInLeg':
          'wallClimb 55, shortDropBounce 41, kickHighRound 40, '
          'kickSideDouble 38, kneelChildTalk 36, repairCrouch 30, '
          'limitOverdrive 28, boxPickUp 27, boxPutDown 27',
    },
  },
  'low_rain_clear': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 46, ledgeQuickUp 41, ledgeJumpUp 33, ledgeJumpUpRun 31, '
          'robot 28, lie 27, ledgeQuickUpRun 26',
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg': 'wallClimb 33, emoSulk 32, kickSideDouble 30',
    },
    'male': {
      'red armInHead': 'ledgeDrop 86, fall 81, ropeClimb 72, swordCut 62',
      'red armInLeg': 'swimOut 62',
      'red handInHand': 'emoShock 62, stance 62',
      'red sleeveInHead': 'ropeClimb 63',
      'yellow armInHead':
          'clubCheer 47, chainClubB 28, wallKickLeft 28, wallKickRight 28, '
          'bigWave 26',
      'yellow armInLeg':
          'boxPickUp 53, boxPutDown 53, repairCrouch 52, pushUp 50, '
          'kickHighRound 46, ledgeClimbUp 40, shortSpinDrop 39, '
          'partyCrawl 36, fallCurlUp 33, minePlace 33, shortWideRock 31, '
          'stackGetUp 27',
      'yellow handInHand': 'standCrossedRock 31, shiverCold 28',
      'yellow hemInLeg':
          'dramaCartwheel 60, kickSideDouble 50, shortDropBounce 44, '
          'repairCrouch 41, wallClimb 40, kickHighRound 39, '
          'kneelChildTalk 35, kickSpinHigh 29, limitOverdrive 28, '
          'partyCrawl 28, boxPickUp 26, boxPutDown 26, hatchIn 26, '
          'poseSitBack 26',
      'yellow sleeveInHead':
          'ledgeDrop 49, fall 48, poseArmOnHead 45, poseArmOnHeadMirror 45, '
          'swordCut 41, clubCheer 37, chainClubB 31, swordStance 28, '
          'energyFinger 27',
    },
  },
  'low_rain_gloss': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 46, ledgeQuickUp 41, ledgeJumpUp 33, ledgeJumpUpRun 31, '
          'robot 28, lie 27, ledgeQuickUpRun 26',
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg': 'wallClimb 33, emoSulk 32, kickSideDouble 30',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 59, ledgeQuickUp 57, ledgeJumpUp 49, robot 42, lie 41, '
          'ledgeJumpUpRun 27',
      'yellow hemInLeg':
          'wallClimb 55, shortDropBounce 41, kickHighRound 40, '
          'kickSideDouble 38, kneelChildTalk 36, repairCrouch 30, '
          'limitOverdrive 28, boxPickUp 27, boxPutDown 27',
    },
  },
  'low_rain_ripples': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 33, poseArmOnHeadMirror 33',
      'yellow armInTrunk':
          'swimOut 50, ledgeQuickUp 47, ledgeJumpUpRun 42, ledgeJumpUp 39, '
          'robot 33, lie 31, ledgeQuickUpRun 26',
      'yellow handInHand': 'energyFire 27, energyHold 27',
      'yellow hemInLeg': 'groundPoundLand 30',
    },
    'male': {
      'red armInTrunk': 'ledgeQuickUp 64, swimOut 64',
      'yellow armInHead': 'poseArmOnHead 31, poseArmOnHeadMirror 30',
      'yellow armInTrunk':
          'ledgeJumpUp 55, robot 47, lie 45, ledgeJumpUpRun 42, '
          'ledgeQuickUpRun 31, sofaFlop 31, dead 26',
      'yellow handInHand': 'ropeClimb 30, energyHold 29, energyFire 28',
      'yellow hemInLeg':
          'wallClimb 46, shortDropBounce 44, kneelChildTalk 37, '
          'kickSideDouble 35, repairCrouch 33, kickHighRound 32, '
          'partyCrawl 30, limitOverdrive 28, ledgeClimbUp 26',
    },
  },
  'low_rain_two_tone': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 28, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 44, ledgeQuickUp 39, ledgeJumpUp 31, ledgeJumpUpRun 30, '
          'lie 26, robot 26',
      'yellow hemInLeg':
          'wallClimb 34, emoSulk 32, dramaCartwheel 31, repairCrouch 26',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 57, ledgeQuickUp 56, ledgeJumpUp 47, robot 41, lie 39, '
          'ledgeJumpUpRun 28',
      'yellow hemInLeg':
          'wallClimb 51, kickHighRound 43, kickSideDouble 41, '
          'repairCrouch 36, kneelChildTalk 34, shortDropBounce 34, '
          'limitOverdrive 28',
    },
  },
  'low_rain_wedge': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 29',
      'yellow armInTrunk':
          'swimOut 50, ledgeQuickUp 46, ledgeJumpUpRun 39, ledgeJumpUp 38, '
          'robot 32, lie 30',
      'yellow handInHand': 'energyHold 26',
      'yellow hemInLeg': 'shortKickSpin 33',
    },
    'male': {
      'red armInTrunk': 'swimOut 62, ledgeQuickUp 61',
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 29',
      'yellow armInTrunk':
          'ledgeJumpUp 52, lie 46, robot 45, ledgeJumpUpRun 39, sofaFlop 31, '
          'ledgeQuickUpRun 29',
      'yellow handInHand': 'energyHold 27, ropeClimb 27, energyFire 26',
      'yellow hemInLeg':
          'kneelChildTalk 45, kickSideDouble 43, wallClimb 43, '
          'kickHighRound 37, repairCrouch 36, shortDropBounce 32, '
          'dramaCartwheel 28, limitOverdrive 28, partyCrawl 28, '
          'ladderClimb 26',
    },
  },
  'low_robe_satin': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 38, poseArmOnHeadMirror 37',
      'yellow armInTrunk':
          'swimOut 42, ledgeQuickUp 38, ledgeJumpUpRun 31, ledgeJumpUp 29, '
          'lie 26',
      'yellow handInHand': 'energyHold 27',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 35, poseArmOnHeadMirror 35',
      'yellow armInLeg': 'swimOut 28',
      'yellow armInTrunk':
          'ledgeQuickUp 52, swimOut 52, ledgeJumpUp 43, robot 36, lie 35',
      'yellow hemInLeg':
          'wallClimb 38, kickHighRound 37, repairCrouch 30, '
          'shortDropBounce 29, ledgeClimbUp 28, limitOverdrive 28',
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
  'low_scarf_bandana': {'female': {}, 'male': {}},
  'low_scarf_bandana_under': {'female': {}, 'male': {}},
  'low_scarf_dots': {'female': {}, 'male': {}},
  'low_scarf_dots_under': {'female': {}, 'male': {}},
  'low_scarf_fluffy': {
    'female': {
      'red bagInLeg':
          'swimOut 74, kickFront 72, kickLowFlurry 69, pushUp 68, '
          'stackGetUp 63',
      'yellow bagInBody': 'doorPull 33',
      'yellow bagInLeg':
          'kickHandstand 60, fallCurlUp 54, kickSnap 46, kickKungFu 37, '
          'runCrash 37, fallSlipGetUp 36, minePlace 36, dramaSplits 32, '
          'kickSpinBack 31',
    },
    'male': {
      'red bagInLeg':
          'kickLowFlurry 85, kickFront 79, swimOut 72, stackGetUp 67',
      'yellow bagInBody': 'emoLonging 29, emoJoyTears 28, energyFinger 27',
      'yellow bagInLeg':
          'pushUp 59, kickHandstand 51, kickSnap 46, minePlace 34, '
          'runCrash 32, kickSpinBack 26',
    },
  },
  'low_scarf_fluffy_under': {'female': {}, 'male': {}},
  'low_scarf_knit': {
    'female': {
      'red bagInLeg': 'kickFront 80, swimOut 69, pushUp 65',
      'yellow bagInBody':
          'doorPull 50, emoJoyTears 50, emoLonging 50, fidget 46, '
          'fieldKnees 40, pushUp 33, swimForward 33, riverBow 31, crawl 30, '
          'dogeza 30, sadKneel 30, standCrossedRock 29, benchListen 28, '
          'bizMarkie 28, emoExhaustion 28, emoLaughter 28, longJump 28, '
          'lookUpHuge 28, stackWalk 28, clubSpread 27, emoBlankStare 27, '
          'emoLoneliness 27, fleeRun 27, grenadeThrow 27, poseSitBack 27, '
          'poseSitBackMirror 27, throwWindup 27, tomAndJerry 27, '
          'chainClub 26, clubWave 26, dead 26, dramaScream 26, '
          'drinkPotion 26, emoDrained 26, fallCurlUp 26, fallDiveOver 26, '
          'headbang 26, lookDownEdge 26, newSchoolShake 26, nodRoll 26, '
          'poseHipsBackMirror 26, riverKnees 26, rooftop 26, smurf 26',
      'yellow bagInLeg':
          'kickLowFlurry 58, stackGetUp 54, kickKungFu 53, fallCurlUp 50, '
          'kickHandstand 41, kickSnap 36, kickSpinBack 36, minePlace 36, '
          'fallSlipGetUp 27',
    },
    'male': {
      'red bagInLeg': 'kickLowFlurry 77, stackGetUp 74, swimOut 70',
      'yellow bagInLeg':
          'kickFront 49, kickKungFu 47, kickHandstand 46, pushUp 38, '
          'minePlace 37, kickSnap 35, fallSlipGetUp 26',
    },
  },
  'low_scarf_knit_under': {'female': {}, 'male': {}},
  'low_scarf_pattern': {
    'female': {
      'red bagInBody': 'doorPull 63',
      'red bagInLeg':
          'swimOut 83, kickLowFlurry 71, kickHandstand 68, kickFront 67, '
          'stackGetUp 67, pushUp 64, kickKungFu 62, kickSnap 62',
      'yellow bagInBody':
          'fidget 50, fieldKnees 39, emoLonging 36, pushUp 33, '
          'swimForward 33, emoNostalgia 32, riverBow 31, crawl 30, '
          'dogeza 30, sadKneel 30, benchListen 28, bizMarkie 28, '
          'emoExhaustion 28, emoLaughter 28, longJump 28, lookUpHuge 28, '
          'stackWalk 28, clubSpread 27, emoBlankStare 27, emoLoneliness 27, '
          'fleeRun 27, grenadeThrow 27, poseSitBack 27, '
          'poseSitBackMirror 27, standCrossedRock 27, throwWindup 27, '
          'tomAndJerry 27, weld 27, chainClub 26, clubWave 26, dead 26, '
          'dramaScream 26, drinkPotion 26, emoDrained 26, emoGrubby 26, '
          'emoRelief 26, fallCurlUp 26, fallDiveOver 26, headbang 26, '
          'lookDownEdge 26, newSchoolShake 26, nodRoll 26, '
          'poseHipsBackMirror 26, riverKnees 26, rooftop 26, smurf 26',
      'yellow bagInLeg':
          'minePlace 60, fallCurlUp 52, fallSlipGetUp 51, '
          'poseSitBackMirror 39, dramaSplits 38, kickSpinBack 37, '
          'runCrash 37, fallThrownBack 35',
    },
    'male': {
      'red bagInLeg':
          'swimOut 71, kickSpinBack 65, kickSnap 63, kickFront 62, '
          'kickHandstand 62, stackGetUp 62, kickKungFu 61',
      'yellow bagInLeg':
          'kickLowFlurry 54, minePlace 46, pushUp 38, fallSlipGetUp 35',
    },
  },
  'low_scarf_pattern_under': {'female': {}, 'male': {}},
  'low_scarf_plaid': {
    'female': {
      'red bagInLeg':
          'kickFront 80, pushUp 72, swimOut 72, kickLowFlurry 69, '
          'stackGetUp 65, kickHandstand 62',
      'yellow bagInBody':
          'doorPull 39, fidget 29, fieldKnees 28, energyFinger 27',
      'yellow bagInLeg':
          'kickKungFu 60, kickSnap 60, fallCurlUp 51, kickSpinBack 51, '
          'minePlace 51, runCrash 51, fallSlipGetUp 44, fieldKnees 40, '
          'bedGetIn 37, bedGetUp 37, dramaSplits 30, poseSitBack 26',
    },
    'male': {
      'red bagInLeg':
          'kickFront 74, kickKungFu 73, swimOut 71, kickLowFlurry 70, '
          'kickSnap 69, stackGetUp 67, kickSpinBack 61',
      'yellow bagInLeg':
          'kickHandstand 59, fallSlipGetUp 58, pushUp 55, runCrash 48, '
          'minePlace 42, bedGetIn 29',
    },
  },
  'low_scarf_plaid_under': {'female': {}, 'male': {}},
  'low_scarf_silk': {
    'female': {
      'yellow bagInLeg':
          'kickLowFlurry 41, pushUp 38, stackGetUp 37, kickFront 33, '
          'swimOut 28',
    },
    'male': {'yellow bagInLeg': 'pushUp 28'},
  },
  'low_scarf_silk_under': {'female': {}, 'male': {}},
  'low_scarf_stripes': {
    'female': {
      'red bagInLeg':
          'kickFront 87, kickKungFu 75, kickLowFlurry 75, swimOut 75, '
          'stackGetUp 74, kickHandstand 69, kickSnap 66, pushUp 64, '
          'kickSpinBack 62',
      'yellow bagInBody':
          'doorPull 58, fidget 36, fieldKnees 35, pushUp 33, swimForward 33, '
          'emoJoyTears 31, emoLonging 31, riverBow 31, crawl 30, dogeza 30, '
          'sadKneel 30, benchListen 28, bizMarkie 28, emoExhaustion 28, '
          'emoLaughter 28, longJump 28, lookUpHuge 28, stackWalk 28, '
          'clubSpread 27, emoBlankStare 27, emoLoneliness 27, emoWorry 27, '
          'fleeRun 27, grenadeThrow 27, poseSitBack 27, '
          'poseSitBackMirror 27, throwWindup 27, tomAndJerry 27, '
          'chainClub 26, clubWave 26, dead 26, dramaScream 26, '
          'drinkPotion 26, emoDrained 26, fallCurlUp 26, fallDiveOver 26, '
          'headbang 26, lookDownEdge 26, newSchoolShake 26, nodRoll 26, '
          'poseHipsBackMirror 26, riverKnees 26, rooftop 26, smurf 26',
      'yellow bagInLeg':
          'fallSlipGetUp 51, minePlace 51, runCrash 50, dramaSplits 47, '
          'fallCurlUp 46, poseSitBackMirror 46, fieldKnees 41, '
          'fallThrownBack 40, fallWornOut 37, partyCrawl 37, getUp 36, '
          'jumpBigForward 34, offBalance 34, lie 33, groundPoundStart 31, '
          'groundPoundLand 27, poseSitBack 27',
    },
    'male': {
      'red bagInLeg':
          'kickFront 76, swimOut 73, kickLowFlurry 68, kickKungFu 67, '
          'kickHandstand 66',
      'yellow bagInLeg':
          'stackGetUp 60, kickSpinBack 57, kickSnap 51, minePlace 41, '
          'pushUp 41, fallSlipGetUp 32, runCrash 28',
    },
  },
  'low_scarf_stripes_under': {'female': {}, 'male': {}},
  'low_school_blouse_bow': {
    'female': {
      'yellow handInHand':
          'poseArmsFoldedMirror 32, emoHollowDread 28, emoContempt 26, '
          'emoUnimpressed 26, leanWall 26, poseArmsFolded 26',
    },
    'male': {'yellow handInHand': 'standCrossedRock 28'},
  },
  'low_school_jumper': {
    'female': {},
    'male': {
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg':
          'kickHighRound 30, wallClimb 30, ledgeClimbUp 28, '
          'limitOverdrive 28, repairCrouch 27',
    },
  },
  'low_school_shirt_tie': {
    'female': {
      'yellow handInHand':
          'emoHollowDread 45, leanWall 44, poseArmsFoldedMirror 44, '
          'emoContempt 41, emoUnimpressed 41, poseArmsFolded 41, '
          'emoShyness 34, poseHemKickMirror 33, poseHandsFront 31',
    },
    'male': {'yellow handInHand': 'standCrossedRock 30'},
  },
  'low_school_shirt_tie_short': {
    'female': {
      'yellow handInHand':
          'emoContempt 29, emoUnimpressed 29, leanWall 29, poseArmsFolded 29',
    },
    'male': {
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 39, ledgeClimbUp 28, '
          'limitOverdrive 28, partyCrawl 26',
    },
  },
  'low_shirt_buffalo': {
    'female': {
      'yellow armInLeg': 'boxPutDown 37, boxPickUp 36',
      'yellow handInHand':
          'emoContentment 33, emoShyness 33, emoStrainPucker 33, '
          'eshakuFolded 33, keireiFolded 33, saikeireiFolded 33, '
          'poseArmsFolded 27, poseHemKickMirror 27',
      'yellow hemInLeg': 'wallClimb 29',
    },
    'male': {
      'yellow armInLeg': 'boxPutDown 32, boxPickUp 31',
      'yellow armInTrunk': 'swimOut 40, ledgeQuickUp 39, ledgeJumpUp 30',
      'yellow handInHand': 'poseArmsFolded 29',
      'yellow hemInLeg': 'wallClimb 30',
    },
  },
  'low_shirt_kurta': {
    'female': {
      'yellow armInTrunk':
          'swimOut 45, ledgeQuickUp 41, ledgeJumpUp 32, robot 28, lie 26',
      'yellow hemInLeg': 'wallClimb 28',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 33, ledgeQuickUp 32',
      'yellow handInHand': 'poseArmsFolded 29',
      'yellow hemInLeg': 'wallClimb 30, kickHighRound 26',
    },
  },
  'low_shirt_rolled': {
    'female': {
      'yellow armInLeg': 'boxPickUp 30, boxPutDown 30',
      'yellow hemInLeg': 'wallClimb 28',
    },
    'male': {
      'yellow armInLeg': 'boxPutDown 32, boxPickUp 31',
      'yellow armInTrunk': 'ledgeQuickUp 27, swimOut 27',
      'yellow handInHand': 'poseArmsFolded 29',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 29, partyCrawl 29, repairCrouch 29, '
          'hatchIn 28, limitOverdrive 28',
    },
  },
  'low_shirt_scraps': {
    'female': {
      'yellow armInTrunk': 'swimOut 32, ledgeQuickUp 28',
      'yellow hemInLeg': 'wallClimb 33, repairCrouch 27',
    },
    'male': {
      'yellow armInTrunk':
          'swimOut 46, ledgeQuickUp 45, ledgeJumpUp 36, robot 30, lie 28',
      'yellow hemInLeg':
          'wallClimb 47, kickHighRound 41, repairCrouch 33, '
          'limitOverdrive 28, partyCrawl 27',
    },
  },
  'low_shirt_sunburst': {
    'female': {
      'yellow armInLeg': 'boxPickUp 34, boxPutDown 34, swimOut 27',
      'yellow handInHand':
          'emoShyness 35, eshakuFolded 32, keireiFolded 32, '
          'saikeireiFolded 32, emoContentment 31, emoStrainPucker 30, '
          'poseHemKick 30, poseHemKickMirror 27',
      'yellow hemInLeg': 'wallClimb 30',
    },
    'male': {
      'yellow armInLeg': 'boxPutDown 33, swimOut 33, boxPickUp 32',
      'yellow armInTrunk': 'swimOut 38, ledgeQuickUp 37, ledgeJumpUp 28',
      'yellow hemInLeg':
          'kickHighRound 42, wallClimb 41, ledgeClimbUp 29, limitOverdrive 28',
    },
  },
  'low_shirt_tied_plaid': {
    'female': {
      'yellow armInLeg': 'boxPutDown 40, boxPickUp 38',
      'yellow armInTrunk': 'fidget 26',
      'yellow handInHand':
          'emoContempt 45, emoHollowDread 45, emoUnimpressed 45, '
          'leanWall 45, poseArmsFolded 45, poseArmsFoldedMirror 45',
    },
    'male': {'yellow handInHand': 'standCrossedRock 27'},
  },
  'low_shirt_tropic_open': {
    'female': {
      'yellow armInLeg': 'boxPickUp 37, boxPutDown 37, swimOut 36',
      'yellow handInHand':
          'emoShyness 33, emoStrainPucker 33, poseHemKick 33, '
          'poseHemKickMirror 32, emoContentment 31, eshakuFolded 31, '
          'keireiFolded 31, saikeireiFolded 31',
      'yellow hemInLeg': 'wallClimb 33',
    },
    'male': {
      'yellow armInLeg': 'swimOut 36, boxPutDown 33, boxPickUp 32',
      'yellow armInTrunk': 'swimOut 41, ledgeQuickUp 37, ledgeJumpUp 32',
      'yellow hemInLeg':
          'wallClimb 40, kickHighRound 35, repairCrouch 30, '
          'shortDropBounce 28, kneelChildTalk 26',
    },
  },
  'low_shoe_drips': {'female': {}, 'male': {}},
  'low_shoe_fisherman': {'female': {}, 'male': {}},
  'low_shoe_gladiator': {'female': {}, 'male': {}},
  'low_shoe_lattice': {'female': {}, 'male': {}},
  'low_shoe_light': {
    'female': {'yellow legInLeg': 'smurf 28'},
    'male': {},
  },
  'low_shoe_loafer': {'female': {}, 'male': {}},
  'low_shoe_mules_fluffy': {'female': {}, 'male': {}},
  'low_shoe_ribbed': {'female': {}, 'male': {}},
  'low_shoe_slingback': {'female': {}, 'male': {}},
  'low_shoe_sport_sandal': {'female': {}, 'male': {}},
  'low_shoe_strapped': {'female': {}, 'male': {}},
  'low_shoe_toes': {'female': {}, 'male': {}},
  'low_shorts_big_eyelets': {'female': {}, 'male': {}},
  'low_shorts_board': {'female': {}, 'male': {}},
  'low_shorts_brocade': {'female': {}, 'male': {}},
  'low_shorts_chains': {'female': {}, 'male': {}},
  'low_shorts_faded_black': {'female': {}, 'male': {}},
  'low_shorts_gym': {'female': {}, 'male': {}},
  'low_shorts_gym_piped': {'female': {}, 'male': {}},
  'low_shorts_sailor': {'female': {}, 'male': {}},
  'low_shorts_satin_lace': {'female': {}, 'male': {}},
  'low_shorts_wings': {'female': {}, 'male': {}},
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
  'low_skirt_argyle_hearts': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 152, crawl 93, dogeza 93, fallSlipFeetUp 93, '
          'groundPoundLand 93, ladderClimb 93, ladderClimbTop 93, '
          'runCrash 93, seizaBow 93, tableListen 93, benchLaugh 92, '
          'dramaSplits 92, fallBuckle 92, landHard 92, doubleJump 91, '
          'fallThrownBack 91, groundPoundStart 91, hatchOut 91, '
          'offBalance 91, shortSpinDrop 91, sit 91, standUp 91, '
          'boxPickUp 90, fallWornOut 90, getUp 90, hatchIn 90, revive 90, '
          'sofaFlop 90, fallSlipGetUp 89, stoolDrink 89, minePlace 88, '
          'fallCurlUp 87, kickKungFu 87, secondHop 87, stoolSit 87, fall 85, '
          'boxPutDown 84, jumpBig 83, stackGetUp 83, wallKickLeft 83, '
          'wallKickRight 83, bedGetIn 82, groundPoundFall 82, '
          'poseSitBack 82, kickFront 81, shrineBow 81, boxDuck 80, '
          'poseSitBackMirror 80, emoSulk 79, benchSit 78, benchUp 78, '
          'swimOut 78, kickSnap 77, kickSpinBack 77, lie 77, bedGetUp 75, '
          'shortKickSpin 75, benchListen 74, emoGrief 74, fallKneesHands 73, '
          'tableTalk 72, longJump 70, partyCrawl 70, stoolOff 70, pushUp 69, '
          'cheerBunnyHop 68, shortDropBounce 68, stackKnockedOver 68, '
          'petAnimal 67, cheerFlip 65, dramaScream 64, kickJump 64',
      'yellow clothOffFloor':
          'crawl 135, landHard 95, fallKneesHands 90, fallSlipGetUp 80, '
          'emoGrief 76, fallBuckle 67, fallFaceFirst 67, seizaBow 66, '
          'fallCollapse 62, kneel 60',
      'yellow legThroughCloth':
          'stoolIdle 46, kickSpinHigh 45, wallClimb 37, repairCrouch 34, '
          'kneel 33, land 32, jumpBigForward 29, kneelChildTalk 21, '
          'dramaHairToss 18, kneelToChild 12, kneelChildUp 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 176, dramaSplits 105, bedGetIn 92, bedGetUp 92, '
          'partyCrawl 92, poseSitBack 87, shortSpinDrop 87, boxPickUp 84, '
          'boxPutDown 84, poseSitBackMirror 84, wallKickRight 84, '
          'groundPoundStart 81, kickKungFu 81, runCrash 81, '
          'fallThrownBack 80, shortKickSpin 80, pushUp 79, hatchOut 78, '
          'kickFront 78, wallKickLeft 78, fallCurlUp 77, hatchIn 77, '
          'getUp 75, jumpBigForward 75, swimOut 74, fallSlipFeetUp 72, '
          'groundPoundLand 72, kickSnap 72, lie 70, offBalance 69, sit 68, '
          'seizaBow 66, fallWornOut 65, doubleJump 63, minePlace 63, '
          'standUp 63, dogeza 60, stackGetUp 57, repairCrouch 56, '
          'longJump 54, shortDropBounce 54',
      'yellow clothOffFloor':
          'crawl 171, fallKneesHands 108, dogeza 100, landHard 96, '
          'fallBuckle 76, seizaBow 68, fallCollapse 64, fallFaceFirst 61',
      'yellow legThroughCloth':
          'wallClimb 52, benchSit 50, benchUp 50, kickSpinBack 45, '
          'kneelChildUp 43, kneelChildTalk 42, ladderClimb 42, secondHop 40, '
          'kneel 38, fallSlipGetUp 37, boxDuck 36, kickHighRound 36, '
          'kickLowFlurry 36, kneelToChild 35, stoolOff 35, stoolSit 33, '
          'emoSulk 32, crawl 31, kickSpinHigh 30, stoolIdle 30, '
          'stoolDrink 29, kickSideDouble 27, ladderClimbTop 27, landHard 27, '
          'crouchWalk 24, fall 24, stackKnockedOver 24, kickJump 23, '
          'limitWildWings 23, revive 22, limitOverdrive 20, sadKneel 20, '
          'sofaFlop 20, groundPoundFall 19, fallKneesHands 18, '
          'fallBuckle 16, benchListen 14, fallTripReach 12, jumpBig 12, '
          'bow 11, rideOllie_b47 11',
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
  'low_skirt_brocade_ruffles': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 263, shortSpinDrop 245, kickHandstand 216, '
          'kickSpinHigh 210, kickFront 173, fallDiveOver 165, '
          'walkPocket 135, shyTwist 132, wallKickRight 131, '
          'wallKickLeft 129, chainRiver 122, kickSpinBack 121, '
          'wipeGlass 117, happyFeet 115, ladderClimbTop 97, '
          'fallThrownBack 91, dogeza 88, standUp 87, seizaBow 86, '
          'kickKungFu 85, poseSitBackMirror 85, fallCurlUp 84, '
          'fallWornOut 84, getUp 84, bedGetUp 83, runCrash 83, sit 83, '
          'groundPoundStart 82, jumpBigForward 82, bedGetIn 81, '
          'groundPoundLand 81, lie 80, poseSitBack 80, fallSlipFeetUp 79, '
          'ladderClimb 79, benchSit 78, benchUp 78, doubleJump 78, '
          'pushUp 77, kickSnap 76, minePlace 72, hatchIn 71, hatchOut 68, '
          'kickHighRound 68, longJump 67, secondHop 67, stoolOff 66, '
          'offBalance 65, wallClimb 65, boxPickUp 62, repairCrouch 62, '
          'dramaSplits 60, boxPutDown 58',
      'yellow clothOffFloor':
          'crawl 153, landHard 123, emoGrief 114, seizaBow 103, '
          'fallKneesHands 101, fallSlipGetUp 94, dogeza 85, '
          'fallFaceFirst 80, fallCollapse 78, kneel 78, emoLoneliness 72, '
          'fallBuckle 72, sadKneel 70',
      'yellow legThroughCloth':
          'stoolIdle 49, stackGetUp 47, fallKneesHands 45, landHard 45, '
          'partyCrawl 43, kneelChildTalk 42, kneelToChild 42, '
          'kneelChildUp 41, kneel 40, dead 35, fallTripReach 35, '
          'fallBellySlide 34, ledgeClimbUp 34, cheerFlip 32, crawl 31, '
          'fall 30, fallSlipGetUp 30, stoolDrink 29, stoolSit 28, '
          'dramaHairToss 26, fallFaceFirst 25, emoLoneliness 24, '
          'emoGrief 23, fallBuckle 22, fallCollapse 22, sadKneel 22, ko 21, '
          'sofaFlop 21, fallDespair 17, fieldKnees 17, sofaSlump 15, '
          'stackKnockedOver 15, dramaScream 14, swimForward 13, '
          'kickLowFlurry 12, shortDropBounce 12, jumpBig 11',
    },
    'male': {
      'red legThroughCloth':
          'shortKickSpin 272, shortSpinDrop 255, fallTripReach 118, '
          'ladderClimbTop 103, dogeza 95, groundPoundLand 95, bedGetIn 94, '
          'standUp 94, doubleJump 93, poseSitBackMirror 92, '
          'fallThrownBack 90, fallWornOut 90, seizaBow 89, wallClimb 87, '
          'ladderClimb 86, poseSitBack 85, fallSlipFeetUp 84, offBalance 84, '
          'boxPutDown 83, pushUp 83, sit 83, kickSpinHigh 82, '
          'groundPoundStart 79, runCrash 79, kickKungFu 78, kickFront 74, '
          'wallKickLeft 72, kickSnap 69, partyCrawl 69, benchSit 68, '
          'benchUp 68, fallCurlUp 68, repairCrouch 68, shortDropBounce 68, '
          'bedGetUp 67, lie 67, crawl 66, hatchIn 65, jumpBigForward 64, '
          'boxPickUp 63, dramaSplits 63, wallKickRight 62, getUp 61, '
          'hatchOut 60, kickSpinBack 60, stoolOff 59, longJump 57, '
          'kickHandstand 53, stoolIdle 53, stoolSit 53',
      'yellow clothOffFloor':
          'crawl 191, landHard 185, dogeza 108, fallKneesHands 99, '
          'emoGrief 85, fallFaceFirst 85, seizaBow 85, fallCollapse 80, '
          'fallSlipGetUp 60, fallBuckle 58',
      'yellow legThroughCloth':
          'stoolDrink 50, kneel 49, minePlace 47, secondHop 47, '
          'stackGetUp 45, fallBellySlide 37, sadKneel 37, kneelChildUp 35, '
          'fallCollapse 34, boxDuck 33, kneelChildTalk 32, fallFaceFirst 31, '
          'landHard 31, dramaHairToss 29, kneelToChild 27, fallDespair 23, '
          'kickSideDouble 20, kickHighRound 18, ko 18, emoSulk 17, '
          'swimOut 17, riverKnees 16, fieldKnees 13, revive 12, koLying 11',
    },
  },
  'low_skirt_clasp': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 178, fallKneesHands 92, shrineBow 92, sit 92, '
          'stoolSit 92, groundPoundStart 91, landHard 91, standUp 91, '
          'fall 90, fallCurlUp 89, hatchIn 89, partyCrawl 89, crawl 88, '
          'runCrash 88, hatchOut 87, kickJump 87, ladderClimb 87, '
          'shortSpinDrop 87, fallSlipGetUp 86, kickKungFu 86, offBalance 86, '
          'stoolDrink 86, wallKickLeft 86, groundPoundLand 85, seizaBow 84, '
          'benchListen 83, dogeza 83, getUp 82, stoolOff 82, '
          'fallSlipFeetUp 81, poseSitBackMirror 81, fallBuckle 80, '
          'sofaFlop 80, bedGetIn 79, bedGetUp 79, doubleJump 79, '
          'benchSit 78, benchUp 78, kickFront 78, secondHop 78, boxDuck 77, '
          'boxPickUp 77, boxPutDown 77, fallThrownBack 76, jumpBig 76, '
          'kickSnap 75, ladderClimbTop 75, wallKickRight 74, longJump 73, '
          'jumpBigForward 72, tableListen 72, emoGrief 70, emoSulk 70, '
          'groundPoundFall 70, minePlace 70, fallWornOut 69, poseSitBack 69, '
          'stackKnockedOver 67, dramaScream 66, pushUp 66, revive 66, '
          'stackGetUp 65, repairCrouch 64, stoolIdle 64, benchLaugh 62, '
          'dramaSplits 62, wallClimb 61, cheerBunnyHop 59, fallTripReach 59, '
          'kickSpinBack 55, shortDropBounce 54, lie 52, land 51',
      'yellow clothOffFloor':
          'crawl 115, landHard 111, emoGrief 91, seizaBow 88, dogeza 74, '
          'fallKneesHands 69, fallCollapse 68, fallFaceFirst 66, kneel 65, '
          'emoLoneliness 59',
      'yellow legThroughCloth':
          'cheerFlip 50, kneelChildTalk 42, kneelToChild 40, '
          'kneelChildUp 39, kneel 33, kickLowFlurry 32, swimOut 26, '
          'dramaHairToss 16, runningMan 16, shortKickSpin 16, riverKnees 12, '
          'fallDiveOver 11, kickSideDouble 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 181, sofaFlop 95, jumpBig 92, kickJump 92, '
          'shrineBow 91, crawl 90, fallSlipGetUp 89, ladderClimb 85, '
          'fall 83, standUp 83, ladderClimbTop 80, seizaBow 80, '
          'kickKungFu 79, landHard 79, stoolIdle 79, boxDuck 77, '
          'kickLowFlurry 77, wallKickRight 77, fallKneesHands 76, '
          'stoolOff 76, kickFront 75, fallThrownBack 74, offBalance 74, '
          'revive 73, stoolDrink 72, kickSnap 70, runCrash 70, '
          'groundPoundFall 69, partyCrawl 69, dramaSplits 68, longJump 67, '
          'kickSpinBack 66, sit 65, doubleJump 63, poseSitBackMirror 62, '
          'bedGetUp 61, jumpBigForward 61, pushUp 61, bedGetIn 60, '
          'fallWornOut 60, groundPoundStart 60, stackGetUp 60, '
          'fallBuckle 59, wallClimb 59, benchSit 57, benchUp 57, '
          'repairCrouch 57, secondHop 56, groundPoundLand 55, minePlace 55, '
          'poseSitBack 55, shortSpinDrop 55, wallKickLeft 55, hatchOut 53',
      'yellow clothOffFloor':
          'crawl 153, landHard 100, fallKneesHands 88, seizaBow 76, '
          'fallCollapse 70',
      'yellow legThroughCloth':
          'shortDropBounce 52, boxPickUp 51, boxPutDown 51, hatchIn 51, '
          'lie 51, fallCurlUp 48, stoolSit 47, fallSlipFeetUp 44, kneel 41, '
          'getUp 36, kneelChildTalk 34, kneelToChild 32, dogeza 31, '
          'kickSideDouble 31, kneelChildUp 31, sadKneel 26, emoSulk 18, '
          'dramaHairToss 17, kickSpinHigh 17, ledgeClimbUp 16, '
          'kickHighRound 15, limitWildWings 15, stackKnockedOver 15, '
          'limitOverdrive 14, crouchWalk 12, boxHook 11, fallTripReach 11, '
          'pickUp 11',
    },
  },
  'low_skirt_corset_waist': {
    'female': {
      'red legThroughCloth':
          'fallDiveOver 327, breakPop 318, limitWildWings 291, '
          'shortKickSpin 277, kickSpinBack 269, kickHandstand 263, '
          'shortSpinDrop 262, kickSpinHigh 223, shortKneeTurn 197, '
          'kickFront 180, skyDive 153, fallSlipGetUp 93, poseSitBack 93, '
          'groundPoundStart 92, poseSitBackMirror 92, runCrash 91, sit 91, '
          'benchUp 90, boxDuck 90, crawl 90, ladderClimb 90, stoolIdle 90, '
          'benchSit 89, fallCurlUp 89, stoolOff 89, groundPoundLand 88, '
          'offBalance 88, bedGetIn 87, kickKungFu 87, groundPoundFall 86, '
          'seizaBow 86, hatchOut 85, ladderClimbTop 85, doubleJump 84, '
          'minePlace 84, lie 83, repairCrouch 83, bedGetUp 82, fall 81, '
          'fallThrownBack 81, hatchIn 81, wallClimb 81, getUp 80, '
          'landHard 80, stoolDrink 80, swimOut 80, fallKneesHands 79, '
          'stoolSit 79, fallWornOut 78, secondHop 78, fallSlipFeetUp 77, '
          'dogeza 76, emoSulk 75, kickSnap 75, kickJump 74, fallBuckle 73, '
          'revive 73, longJump 72, pushUp 71, stackGetUp 71, standUp 71, '
          'sofaFlop 70, jumpBig 69, jumpBigForward 69, ledgeClimbUp 68, '
          'wallKickLeft 67, wallKickRight 67, shrineBow 64, '
          'stackKnockedOver 63, benchListen 62, benchLaugh 61, '
          'dramaSplits 60, cheerFlip 59, emoGrief 58, partyCrawl 58, '
          'tableListen 58, cheerBunnyHop 57, dramaScream 51',
      'yellow clothOffFloor':
          'landHard 124, crawl 120, emoGrief 107, seizaBow 100, '
          'fallSlipGetUp 95, fallKneesHands 83, fallCollapse 81, '
          'fallFaceFirst 72, sadKneel 71, kneel 69, dogeza 68, '
          'emoLoneliness 62',
      'yellow legThroughCloth':
          'boxPutDown 44, kneelChildTalk 43, boxPickUp 35, kneelToChild 33, '
          'land 33, kneel 32, kneelChildUp 32, fallTripReach 30, '
          'emoLoneliness 29, kickHighRound 29, sadKneel 29, '
          'dramaHairToss 27, fieldKnees 25, shortDropBounce 18, '
          'kickSideDouble 12',
    },
    'male': {
      'red legThroughCloth':
          'breakPop 328, limitWildWings 303, shortKickSpin 290, '
          'shortSpinDrop 275, kickHandstand 270, kickSpinBack 256, '
          'shortKneeTurn 252, kickSpinHigh 226, kickFront 171, '
          'dramaCartwheel 122, wallClimb 105, ladderClimbTop 104, '
          'groundPoundLand 95, ladderClimb 95, repairCrouch 95, '
          'fallWornOut 94, boxPickUp 92, groundPoundStart 92, offBalance 92, '
          'seizaBow 92, standUp 91, doubleJump 90, stoolSit 89, '
          'jumpBigForward 87, fallSlipFeetUp 85, runCrash 84, crawl 82, '
          'longJump 82, minePlace 82, dogeza 81, poseSitBackMirror 81, '
          'benchSit 80, benchUp 80, sit 80, stoolOff 80, hatchIn 78, '
          'fallCurlUp 76, kickKungFu 76, shortDropBounce 76, '
          'fallThrownBack 75, bedGetUp 74, poseSitBack 73, hatchOut 71, '
          'boxPutDown 70, kickSnap 67, wallKickLeft 67, bedGetIn 65, '
          'pushUp 65, secondHop 65, getUp 62, lie 62, wallKickRight 62, '
          'stackGetUp 61, stoolDrink 61',
      'yellow clothOffFloor':
          'landHard 211, crawl 171, emoGrief 87, seizaBow 84, '
          'fallCollapse 81, fallKneesHands 79, dogeza 69, fallSlipGetUp 62, '
          'fallFaceFirst 58',
      'yellow legThroughCloth':
          'stoolIdle 47, kneel 38, dramaHairToss 33, partyCrawl 33, '
          'stackKnockedOver 32, dramaSplits 29, kneelChildTalk 28, '
          'kneelChildUp 28, kneelToChild 28, fallBuckle 24, sadKneel 24, '
          'emoSulk 22, kickHighRound 22, fallSlipGetUp 20, boxDuck 16, '
          'fall 15, landHard 15, jumpBig 13',
    },
  },
  'low_skirt_cow': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 169, dogeza 93, ladderClimb 93, stoolIdle 93, '
          'fallBuckle 92, hatchIn 92, offBalance 92, stoolDrink 92, '
          'stoolSit 92, fall 91, hatchOut 91, secondHop 90, shrineBow 90, '
          'groundPoundLand 89, wallKickLeft 89, kickKungFu 87, benchSit 86, '
          'benchUp 86, crawl 86, fallSlipGetUp 86, ledgeClimbUp 86, '
          'benchListen 85, landHard 85, seizaBow 85, emoSulk 84, '
          'shortSpinDrop 84, sit 84, sofaFlop 84, stackGetUp 84, '
          'bedGetIn 83, bedGetUp 83, tableListen 83, fallCurlUp 82, '
          'fallWornOut 82, getUp 82, groundPoundStart 82, kickFront 82, '
          'kickLowFlurry 82, standUp 82, ladderClimbTop 81, minePlace 81, '
          'benchLaugh 79, fallKneesHands 79, revive 79, runCrash 79, '
          'fallThrownBack 78, groundPoundFall 77, kickSnap 77, longJump 77, '
          'wallKickRight 77, emoGrief 76, stoolOff 76, doubleJump 73, '
          'wallClimb 73, boxDuck 70, jumpBigForward 70, jumpBig 69, '
          'dramaScream 67, lie 67, stackKnockedOver 67, fallTripReach 65, '
          'kickSpinBack 65, fallSlipFeetUp 63, cheerBunnyHop 62, '
          'tableTalk 61, shortDropBounce 58, petAnimal 54, cheerFlip 53',
      'yellow clothOffFloor':
          'crawl 121, landHard 110, fallSlipGetUp 90, seizaBow 88, '
          'emoGrief 74, fallKneesHands 73, fallCollapse 67, dogeza 66, '
          'fallFaceFirst 66, kneel 61',
      'yellow legThroughCloth':
          'benchTalk 46, land 46, standFromChair 43, sitChair 41, '
          'repairCrouch 36, kneel 33, openChest 29, kneelChildTalk 18, '
          'pickUp 18, pushUp 18, boxPutDown 17, boxPickUp 16, '
          'dramaHairToss 16, dramaSplits 16, kneelChildUp 13, '
          'kneelToChild 13, riverKnees 12, fallDiveOver 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 150, dramaSplits 94, benchListen 92, bedGetUp 87, '
          'partyCrawl 87, runCrash 86, stackGetUp 86, bedGetIn 85, '
          'benchSit 83, benchUp 83, fallThrownBack 83, pushUp 83, '
          'kickKungFu 82, lie 82, minePlace 82, kickFront 81, '
          'kickLowFlurry 81, poseSitBack 76, jumpBigForward 75, longJump 75, '
          'groundPoundStart 74, kickSnap 74, boxPickUp 73, boxPutDown 73, '
          'fallWornOut 73, poseSitBackMirror 73, standUp 73, seizaBow 71, '
          'fallCurlUp 70, hatchIn 70, hatchOut 70, getUp 68, offBalance 68, '
          'shortSpinDrop 67, fallSlipFeetUp 65, groundPoundLand 65, '
          'ladderClimb 65, sit 60, repairCrouch 59, crawl 58, fall 56, '
          'dogeza 53, doubleJump 53, secondHop 53',
      'yellow clothOffFloor':
          'crawl 151, dogeza 107, fallKneesHands 103, landHard 89, '
          'seizaBow 88, fallBuckle 69, fallCollapse 68, emoGrief 59',
      'yellow legThroughCloth':
          'stoolDrink 52, wallKickLeft 50, kneelChildUp 47, kneelToChild 47, '
          'wallKickRight 46, kneelChildTalk 45, shortDropBounce 45, '
          'kickSideDouble 42, kickJump 41, kneel 39, wallClimb 38, '
          'kickSpinBack 35, fallSlipGetUp 33, emoSulk 31, fallBuckle 31, '
          'revive 31, landHard 29, sadKneel 28, ladderClimbTop 26, '
          'stoolIdle 26, stoolOff 26, crouchWalk 25, fallKneesHands 25, '
          'kickSpinHigh 25, shrineBow 25, boxDuck 23, sofaFlop 23, '
          'dramaScream 22, stoolSit 22, groundPoundFall 20, ledgeClimbUp 18, '
          'limitOverdrive 17, dramaHairToss 16, emoGrief 16, jumpBig 15, '
          'rideOllie_b47 15, rideOllie_b51 15, rideOllie_s60 15, '
          'rideOllie_s80 15, rideOllie_b42 14, kickHighRound 13, '
          'fallTripReach 11, stackKnockedOver 11',
    },
  },
  'low_skirt_flowers_big': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 180, fallCurlUp 93, fallThrownBack 93, hatchIn 93, '
          'hatchOut 93, poseSitBackMirror 93, seizaBow 93, stoolDrink 93, '
          'crawl 92, dogeza 92, fall 92, fallBuckle 92, groundPoundStart 92, '
          'jumpBig 92, kickSpinBack 92, ladderClimbTop 92, secondHop 92, '
          'poseSitBack 91, shortSpinDrop 91, stoolOff 91, benchSit 90, '
          'benchUp 90, getUp 90, lie 90, stoolIdle 90, stoolSit 90, sit 89, '
          'tableListen 89, bedGetUp 88, benchListen 88, boxPutDown 88, '
          'wallKickRight 88, fallKneesHands 87, kickKungFu 87, longJump 87, '
          'offBalance 87, bedGetIn 86, boxPickUp 86, fallSlipGetUp 86, '
          'shrineBow 86, standUp 86, kickJump 85, landHard 85, '
          'fallWornOut 84, wallKickLeft 84, runCrash 83, fallSlipFeetUp 82, '
          'sofaFlop 81, boxDuck 80, emoGrief 79, groundPoundFall 79, '
          'kickFront 79, ladderClimb 79, pushUp 79, dramaScream 77, '
          'doubleJump 76, groundPoundLand 76, kickSnap 76, stackGetUp 76, '
          'cheerBunnyHop 75, shortKickSpin 72, stackKnockedOver 72, '
          'fallTripReach 71, minePlace 71, benchLaugh 69, revive 68, '
          'emoSulk 67, partyCrawl 65, dramaSplits 62, kickSpinHigh 59, '
          'cheerFlip 57, tableTalk 57, repairCrouch 56, shortDropBounce 56',
      'yellow clothOffFloor':
          'landHard 119, crawl 118, emoGrief 84, seizaBow 84, '
          'fallSlipGetUp 74, fallFaceFirst 72, fallKneesHands 71, dogeza 68, '
          'fallCollapse 67, kneel 67, emoLoneliness 61',
      'yellow legThroughCloth':
          'jumpBigForward 48, land 43, kneelChildTalk 42, kneelChildUp 42, '
          'kneelToChild 42, petAnimal 41, wallClimb 35, kneel 33, '
          'swimOut 28, kickLowFlurry 25, openChest 23, dramaHairToss 16, '
          'pickUp 13, kickSideDouble 11, riverKnees 11, runningMan 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 182, ladderClimb 95, stoolIdle 94, '
          'ladderClimbTop 92, hatchIn 91, wallKickRight 91, crawl 90, '
          'sit 89, stoolSit 87, shortSpinDrop 85, bedGetIn 82, benchSit 82, '
          'benchUp 82, dramaSplits 82, fall 81, sofaFlop 81, fallBuckle 80, '
          'shrineBow 80, kickKungFu 79, runCrash 78, offBalance 77, '
          'shortKickSpin 77, wallKickLeft 77, kickFront 76, seizaBow 76, '
          'bedGetUp 75, jumpBig 75, fallTripReach 74, stackKnockedOver 73, '
          'fallSlipGetUp 72, standUp 72, stoolDrink 72, kickSnap 71, '
          'landHard 71, secondHop 71, doubleJump 69, groundPoundFall 69, '
          'dogeza 67, hatchOut 67, partyCrawl 65, fallSlipFeetUp 64, '
          'groundPoundLand 61, jumpBigForward 61, fallThrownBack 60, '
          'poseSitBackMirror 60, longJump 58, fallCurlUp 56, '
          'kickSpinBack 56, stackGetUp 56, groundPoundStart 55, pushUp 55, '
          'fallWornOut 54',
      'yellow clothOffFloor':
          'crawl 157, landHard 109, fallKneesHands 90, fallCollapse 69, '
          'seizaBow 63, emoGrief 59',
      'yellow legThroughCloth':
          'poseSitBack 52, lie 51, repairCrouch 51, wallClimb 51, '
          'minePlace 47, shortDropBounce 47, boxPickUp 46, boxPutDown 46, '
          'getUp 45, kneel 40, emoSulk 39, stoolOff 34, kneelChildTalk 33, '
          'kneelChildUp 33, kneelToChild 33, sadKneel 26, kickSideDouble 25, '
          'kickLowFlurry 24, kickSpinHigh 24, boxDuck 22, revive 22, '
          'fallKneesHands 17, dramaHairToss 16, crouchWalk 11, '
          'ledgeClimbUp 11, limitWildWings 11, pickUp 11',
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
          'walkBouncy 25, walkLoose 25, cheerPrance 24, phoneHangUpLeft 24, '
          'phonePickUpLeft 24, tableTalk 23, benchTalk 22, joyHop 22, '
          'ledgeGrab 22, phoneHangUp 22, phonePickUp 22, boxShuffle 21, '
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
  'low_skirt_fur_points': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 170, benchListen 93, stoolDrink 93, stoolIdle 93, '
          'stoolOff 93, benchSit 92, benchUp 92, fall 91, '
          'groundPoundStart 91, secondHop 91, offBalance 90, '
          'shortSpinDrop 90, stoolSit 90, bedGetIn 89, standUp 89, '
          'seizaBow 88, shrineBow 88, fallBuckle 87, ladderClimb 87, '
          'ledgeClimbUp 87, longJump 87, fallWornOut 86, kickKungFu 86, '
          'emoSulk 85, fallThrownBack 85, dogeza 84, landHard 84, '
          'benchLaugh 83, crawl 83, groundPoundLand 83, partyCrawl 83, '
          'revive 83, sit 83, tableListen 83, wallKickLeft 83, jumpBig 82, '
          'kickFront 82, stackGetUp 82, fallSlipGetUp 81, hatchIn 81, '
          'fallKneesHands 79, groundPoundFall 79, hatchOut 78, minePlace 78, '
          'runCrash 78, wallKickRight 78, bedGetUp 77, emoGrief 77, '
          'kickSnap 77, fallSlipFeetUp 74, getUp 74, sofaFlop 74, '
          'doubleJump 73, fallCurlUp 73, ladderClimbTop 72, '
          'fallTripReach 69, boxDuck 67, dramaScream 66, shortDropBounce 65, '
          'tableTalk 65, wallClimb 65, cheerBunnyHop 64, cheerFlip 64, '
          'jumpBigForward 61, stackKnockedOver 61, dramaSplits 59, lie 56',
      'yellow clothOffFloor':
          'crawl 122, landHard 109, fallSlipGetUp 93, seizaBow 90, '
          'emoGrief 78, fallKneesHands 75, fallFaceFirst 69, '
          'fallCollapse 67, kneel 65, emoLoneliness 59, dogeza 57',
      'yellow legThroughCloth':
          'kickSpinBack 48, petAnimal 46, land 43, benchTalk 42, '
          'repairCrouch 36, kneel 32, openChest 24, kneelChildTalk 19, '
          'pushUp 18, boxPickUp 17, boxPutDown 17, dramaHairToss 15, '
          'pickUp 15, kneelChildUp 14, kneelToChild 14, riverKnees 14',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 150, bedGetUp 93, bedGetIn 92, stoolSit 89, '
          'hatchIn 87, dramaSplits 86, partyCrawl 86, minePlace 85, '
          'runCrash 84, stoolDrink 84, fallThrownBack 83, kickKungFu 82, '
          'kickLowFlurry 82, stackGetUp 82, kickFront 81, lie 81, '
          'benchSit 79, benchListen 77, sit 76, jumpBigForward 75, '
          'poseSitBack 75, poseSitBackMirror 75, kickSnap 74, pushUp 74, '
          'wallKickLeft 74, groundPoundStart 73, offBalance 71, seizaBow 71, '
          'shrineBow 71, standUp 71, fallCurlUp 69, getUp 68, boxPutDown 67, '
          'hatchOut 67, boxPickUp 66, shortSpinDrop 66, fallSlipFeetUp 65, '
          'groundPoundLand 64, benchUp 61, wallKickRight 61, longJump 59, '
          'groundPoundFall 58, ladderClimb 58, fallWornOut 57, '
          'repairCrouch 57, fall 55',
      'yellow clothOffFloor':
          'crawl 152, dogeza 107, fallKneesHands 104, seizaBow 91, '
          'landHard 89, fallBuckle 70, fallCollapse 68',
      'yellow legThroughCloth':
          'dogeza 52, doubleJump 52, kneelChildTalk 48, crawl 47, '
          'kneelChildUp 46, kneelToChild 46, fallSlipGetUp 44, kickJump 39, '
          'kickSideDouble 39, kneel 39, revive 39, secondHop 39, '
          'stoolOff 37, fallBuckle 36, wallClimb 35, sofaFlop 32, '
          'boxDuck 30, ladderClimbTop 30, stoolIdle 30, kickSpinHigh 29, '
          'sadKneel 28, crouchWalk 27, kickSpinBack 25, landHard 23, '
          'fallKneesHands 19, limitWildWings 18, emoSulk 17, '
          'dramaHairToss 16, jumpBig 16, ledgeClimbUp 16, limitOverdrive 16, '
          'rideOllie_b42 16, rideOllie_b47 16, rideOllie_b51 16, '
          'rideOllie_s60 16, rideOllie_s80 16, emoGrief 15, '
          'shortDropBounce 13',
    },
  },
  'low_skirt_hide_snake': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 169, dogeza 93, ladderClimb 93, stoolIdle 93, '
          'fallBuckle 92, hatchIn 92, offBalance 92, stoolDrink 92, '
          'stoolSit 92, fall 91, hatchOut 91, secondHop 90, shrineBow 90, '
          'groundPoundLand 89, wallKickLeft 89, kickKungFu 87, benchSit 86, '
          'benchUp 86, crawl 86, fallSlipGetUp 86, ledgeClimbUp 86, '
          'benchListen 85, landHard 85, seizaBow 85, emoSulk 84, '
          'shortSpinDrop 84, sit 84, sofaFlop 84, stackGetUp 84, '
          'bedGetIn 83, bedGetUp 83, tableListen 83, fallCurlUp 82, '
          'fallWornOut 82, getUp 82, groundPoundStart 82, kickFront 82, '
          'kickLowFlurry 82, standUp 82, ladderClimbTop 81, minePlace 81, '
          'benchLaugh 79, fallKneesHands 79, revive 79, runCrash 79, '
          'fallThrownBack 78, groundPoundFall 77, kickSnap 77, longJump 77, '
          'wallKickRight 77, emoGrief 76, stoolOff 76, doubleJump 73, '
          'wallClimb 73, boxDuck 70, jumpBigForward 70, jumpBig 69, '
          'dramaScream 67, lie 67, stackKnockedOver 67, fallTripReach 65, '
          'kickSpinBack 65, fallSlipFeetUp 63, cheerBunnyHop 62, '
          'tableTalk 61, shortDropBounce 58, petAnimal 54, cheerFlip 53',
      'yellow clothOffFloor':
          'crawl 121, landHard 110, fallSlipGetUp 90, seizaBow 88, '
          'emoGrief 74, fallKneesHands 73, fallCollapse 67, dogeza 66, '
          'fallFaceFirst 66, kneel 61',
      'yellow legThroughCloth':
          'benchTalk 46, land 46, standFromChair 43, sitChair 41, '
          'repairCrouch 36, kneel 33, openChest 29, kneelChildTalk 18, '
          'pickUp 18, pushUp 18, boxPutDown 17, boxPickUp 16, '
          'dramaHairToss 16, dramaSplits 16, kneelChildUp 13, '
          'kneelToChild 13, riverKnees 12, fallDiveOver 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 150, dramaSplits 94, benchListen 92, bedGetUp 87, '
          'partyCrawl 87, runCrash 86, stackGetUp 86, bedGetIn 85, '
          'benchSit 83, benchUp 83, fallThrownBack 83, pushUp 83, '
          'kickKungFu 82, lie 82, minePlace 82, kickFront 81, '
          'kickLowFlurry 81, poseSitBack 76, jumpBigForward 75, longJump 75, '
          'groundPoundStart 74, kickSnap 74, boxPickUp 73, boxPutDown 73, '
          'fallWornOut 73, poseSitBackMirror 73, standUp 73, seizaBow 71, '
          'fallCurlUp 70, hatchIn 70, hatchOut 70, getUp 68, offBalance 68, '
          'shortSpinDrop 67, fallSlipFeetUp 65, groundPoundLand 65, '
          'ladderClimb 65, sit 60, repairCrouch 59, crawl 58, fall 56, '
          'dogeza 53, doubleJump 53, secondHop 53',
      'yellow clothOffFloor':
          'crawl 151, dogeza 107, fallKneesHands 103, landHard 89, '
          'seizaBow 88, fallBuckle 69, fallCollapse 68, emoGrief 59',
      'yellow legThroughCloth':
          'stoolDrink 52, wallKickLeft 50, kneelChildUp 47, kneelToChild 47, '
          'wallKickRight 46, kneelChildTalk 45, shortDropBounce 45, '
          'kickSideDouble 42, kickJump 41, kneel 39, wallClimb 38, '
          'kickSpinBack 35, fallSlipGetUp 33, emoSulk 31, fallBuckle 31, '
          'revive 31, landHard 29, sadKneel 28, ladderClimbTop 26, '
          'stoolIdle 26, stoolOff 26, crouchWalk 25, fallKneesHands 25, '
          'kickSpinHigh 25, shrineBow 25, boxDuck 23, sofaFlop 23, '
          'dramaScream 22, stoolSit 22, groundPoundFall 20, ledgeClimbUp 18, '
          'limitOverdrive 17, dramaHairToss 16, emoGrief 16, jumpBig 15, '
          'rideOllie_b47 15, rideOllie_b51 15, rideOllie_s60 15, '
          'rideOllie_s80 15, rideOllie_b42 14, kickHighRound 13, '
          'fallTripReach 11, stackKnockedOver 11',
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
  'low_skirt_leather_studs': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 169, dogeza 93, ladderClimb 93, stoolIdle 93, '
          'fallBuckle 92, hatchIn 92, offBalance 92, stoolDrink 92, '
          'stoolSit 92, fall 91, hatchOut 91, secondHop 90, shrineBow 90, '
          'groundPoundLand 89, wallKickLeft 89, kickKungFu 87, benchSit 86, '
          'benchUp 86, crawl 86, fallSlipGetUp 86, ledgeClimbUp 86, '
          'benchListen 85, landHard 85, seizaBow 85, emoSulk 84, '
          'shortSpinDrop 84, sit 84, sofaFlop 84, stackGetUp 84, '
          'bedGetIn 83, bedGetUp 83, tableListen 83, fallCurlUp 82, '
          'fallWornOut 82, getUp 82, groundPoundStart 82, kickFront 82, '
          'kickLowFlurry 82, standUp 82, ladderClimbTop 81, minePlace 81, '
          'benchLaugh 79, fallKneesHands 79, revive 79, runCrash 79, '
          'fallThrownBack 78, groundPoundFall 77, kickSnap 77, longJump 77, '
          'wallKickRight 77, emoGrief 76, stoolOff 76, doubleJump 73, '
          'wallClimb 73, boxDuck 70, jumpBigForward 70, jumpBig 69, '
          'dramaScream 67, lie 67, stackKnockedOver 67, fallTripReach 65, '
          'kickSpinBack 65, fallSlipFeetUp 63, cheerBunnyHop 62, '
          'tableTalk 61, shortDropBounce 58, petAnimal 54, cheerFlip 53',
      'yellow clothOffFloor':
          'crawl 121, landHard 110, fallSlipGetUp 90, seizaBow 88, '
          'emoGrief 74, fallKneesHands 73, fallCollapse 67, dogeza 66, '
          'fallFaceFirst 66, kneel 61',
      'yellow legThroughCloth':
          'benchTalk 46, land 46, standFromChair 43, sitChair 41, '
          'repairCrouch 36, kneel 33, openChest 29, kneelChildTalk 18, '
          'pickUp 18, pushUp 18, boxPutDown 17, boxPickUp 16, '
          'dramaHairToss 16, dramaSplits 16, kneelChildUp 13, '
          'kneelToChild 13, riverKnees 12, fallDiveOver 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 150, dramaSplits 94, benchListen 92, bedGetUp 87, '
          'partyCrawl 87, runCrash 86, stackGetUp 86, bedGetIn 85, '
          'benchSit 83, benchUp 83, fallThrownBack 83, pushUp 83, '
          'kickKungFu 82, lie 82, minePlace 82, kickFront 81, '
          'kickLowFlurry 81, poseSitBack 76, jumpBigForward 75, longJump 75, '
          'groundPoundStart 74, kickSnap 74, boxPickUp 73, boxPutDown 73, '
          'fallWornOut 73, poseSitBackMirror 73, standUp 73, seizaBow 71, '
          'fallCurlUp 70, hatchIn 70, hatchOut 70, getUp 68, offBalance 68, '
          'shortSpinDrop 67, fallSlipFeetUp 65, groundPoundLand 65, '
          'ladderClimb 65, sit 60, repairCrouch 59, crawl 58, fall 56, '
          'dogeza 53, doubleJump 53, secondHop 53',
      'yellow clothOffFloor':
          'crawl 151, dogeza 107, fallKneesHands 103, landHard 89, '
          'seizaBow 88, fallBuckle 69, fallCollapse 68, emoGrief 59',
      'yellow legThroughCloth':
          'stoolDrink 52, wallKickLeft 50, kneelChildUp 47, kneelToChild 47, '
          'wallKickRight 46, kneelChildTalk 45, shortDropBounce 45, '
          'kickSideDouble 42, kickJump 41, kneel 39, wallClimb 38, '
          'kickSpinBack 35, fallSlipGetUp 33, emoSulk 31, fallBuckle 31, '
          'revive 31, landHard 29, sadKneel 28, ladderClimbTop 26, '
          'stoolIdle 26, stoolOff 26, crouchWalk 25, fallKneesHands 25, '
          'kickSpinHigh 25, shrineBow 25, boxDuck 23, sofaFlop 23, '
          'dramaScream 22, stoolSit 22, groundPoundFall 20, ledgeClimbUp 18, '
          'limitOverdrive 17, dramaHairToss 16, emoGrief 16, jumpBig 15, '
          'rideOllie_b47 15, rideOllie_b51 15, rideOllie_s60 15, '
          'rideOllie_s80 15, rideOllie_b42 14, kickHighRound 13, '
          'fallTripReach 11, stackKnockedOver 11',
    },
  },
  'low_skirt_leopard': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 169, dogeza 93, ladderClimb 93, stoolIdle 93, '
          'fallBuckle 92, hatchIn 92, offBalance 92, stoolDrink 92, '
          'stoolSit 92, fall 91, hatchOut 91, secondHop 90, shrineBow 90, '
          'groundPoundLand 89, wallKickLeft 89, kickKungFu 87, benchSit 86, '
          'benchUp 86, crawl 86, fallSlipGetUp 86, ledgeClimbUp 86, '
          'benchListen 85, landHard 85, seizaBow 85, emoSulk 84, '
          'shortSpinDrop 84, sit 84, sofaFlop 84, stackGetUp 84, '
          'bedGetIn 83, bedGetUp 83, tableListen 83, fallCurlUp 82, '
          'fallWornOut 82, getUp 82, groundPoundStart 82, kickFront 82, '
          'kickLowFlurry 82, standUp 82, ladderClimbTop 81, minePlace 81, '
          'benchLaugh 79, fallKneesHands 79, revive 79, runCrash 79, '
          'fallThrownBack 78, groundPoundFall 77, kickSnap 77, longJump 77, '
          'wallKickRight 77, emoGrief 76, stoolOff 76, doubleJump 73, '
          'wallClimb 73, boxDuck 70, jumpBigForward 70, jumpBig 69, '
          'dramaScream 67, lie 67, stackKnockedOver 67, fallTripReach 65, '
          'kickSpinBack 65, fallSlipFeetUp 63, cheerBunnyHop 62, '
          'tableTalk 61, shortDropBounce 58, petAnimal 54, cheerFlip 53',
      'yellow clothOffFloor':
          'crawl 121, landHard 110, fallSlipGetUp 90, seizaBow 88, '
          'emoGrief 74, fallKneesHands 73, fallCollapse 67, dogeza 66, '
          'fallFaceFirst 66, kneel 61',
      'yellow legThroughCloth':
          'benchTalk 46, land 46, standFromChair 43, sitChair 41, '
          'repairCrouch 36, kneel 33, openChest 29, kneelChildTalk 18, '
          'pickUp 18, pushUp 18, boxPutDown 17, boxPickUp 16, '
          'dramaHairToss 16, dramaSplits 16, kneelChildUp 13, '
          'kneelToChild 13, riverKnees 12, fallDiveOver 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 150, dramaSplits 94, benchListen 92, bedGetUp 87, '
          'partyCrawl 87, runCrash 86, stackGetUp 86, bedGetIn 85, '
          'benchSit 83, benchUp 83, fallThrownBack 83, pushUp 83, '
          'kickKungFu 82, lie 82, minePlace 82, kickFront 81, '
          'kickLowFlurry 81, poseSitBack 76, jumpBigForward 75, longJump 75, '
          'groundPoundStart 74, kickSnap 74, boxPickUp 73, boxPutDown 73, '
          'fallWornOut 73, poseSitBackMirror 73, standUp 73, seizaBow 71, '
          'fallCurlUp 70, hatchIn 70, hatchOut 70, getUp 68, offBalance 68, '
          'shortSpinDrop 67, fallSlipFeetUp 65, groundPoundLand 65, '
          'ladderClimb 65, sit 60, repairCrouch 59, crawl 58, fall 56, '
          'dogeza 53, doubleJump 53, secondHop 53',
      'yellow clothOffFloor':
          'crawl 151, dogeza 107, fallKneesHands 103, landHard 89, '
          'seizaBow 88, fallBuckle 69, fallCollapse 68, emoGrief 59',
      'yellow legThroughCloth':
          'stoolDrink 52, wallKickLeft 50, kneelChildUp 47, kneelToChild 47, '
          'wallKickRight 46, kneelChildTalk 45, shortDropBounce 45, '
          'kickSideDouble 42, kickJump 41, kneel 39, wallClimb 38, '
          'kickSpinBack 35, fallSlipGetUp 33, emoSulk 31, fallBuckle 31, '
          'revive 31, landHard 29, sadKneel 28, ladderClimbTop 26, '
          'stoolIdle 26, stoolOff 26, crouchWalk 25, fallKneesHands 25, '
          'kickSpinHigh 25, shrineBow 25, boxDuck 23, sofaFlop 23, '
          'dramaScream 22, stoolSit 22, groundPoundFall 20, ledgeClimbUp 18, '
          'limitOverdrive 17, dramaHairToss 16, emoGrief 16, jumpBig 15, '
          'rideOllie_b47 15, rideOllie_b51 15, rideOllie_s60 15, '
          'rideOllie_s80 15, rideOllie_b42 14, kickHighRound 13, '
          'fallTripReach 11, stackKnockedOver 11',
    },
  },
  'low_skirt_mail': {
    'female': {
      'red legThroughCloth':
          'partyCrawl 93, tableListen 91, fallSlipGetUp 88, ledgeClimbUp 88, '
          'shrineBow 87, stoolDrink 87, crawl 86, doubleJump 86, '
          'emoGrief 86, kickKungFu 86, groundPoundFall 85, '
          'groundPoundStart 85, secondHop 85, lie 84, dramaScream 83, '
          'kickFront 83, ladderClimb 83, standUp 83, fall 82, hatchOut 82, '
          'benchLaugh 81, wallKickRight 81, cheerBunnyHop 80, hatchIn 80, '
          'revive 79, kickSnap 77, cheerFlip 76, offBalance 76, '
          'fallBuckle 75, fallTripReach 75, runCrash 75, benchSit 74, '
          'benchUp 74, sit 74, wallKickLeft 74, fallWornOut 73, '
          'tableTalk 73, wallClimb 73, dogeza 72, bedGetIn 71, pushUp 71, '
          'groundPoundLand 70, kickHandstand 70, seizaBow 68, bedGetUp 66, '
          'fallCurlUp 65, boxPickUp 60, petAnimal 60, wallSlideLeft 56, '
          'benchTalk 55',
      'yellow clothOffFloor':
          'crawl 133, landHard 93, fallKneesHands 88, fallSlipGetUp 77, '
          'fallFaceFirst 67, seizaBow 67, emoGrief 61, fallCollapse 61, '
          'fallBuckle 60, kneel 58',
      'yellow legThroughCloth':
          'fallThrownBack 46, longJump 45, stackGetUp 45, jumpBig 42, '
          'land 41, wallSlideRight 41, repairCrouch 36, ladderClimbTop 35, '
          'kneel 33, benchListen 24, jumpBigForward 24, openChest 22, '
          'kneelChildTalk 21, boxPutDown 20, minePlace 19, dramaHairToss 15, '
          'fallSlipFeetUp 15, getUp 14, pickUp 14, kneelChildUp 13, '
          'kneelToChild 13, landHard 11',
    },
    'male': {
      'red legThroughCloth':
          'partyCrawl 94, bedGetUp 93, poseSitBack 92, pushUp 89, '
          'dramaSplits 84, poseSitBackMirror 84, kickLowFlurry 83, '
          'minePlace 83, hatchOut 82, kickFront 82, kickKungFu 82, lie 82, '
          'fallThrownBack 81, groundPoundStart 81, hatchIn 81, runCrash 81, '
          'fallCurlUp 78, bedGetIn 77, getUp 76, groundPoundLand 76, '
          'wallKickRight 76, fallSlipFeetUp 75, jumpBigForward 74, '
          'kickSnap 74, offBalance 72, fallWornOut 71, sit 70, seizaBow 69, '
          'shortSpinDrop 69, doubleJump 67, standUp 67, stackGetUp 66, '
          'kickSpinBack 65, dogeza 64, longJump 61, repairCrouch 60, '
          'boxPickUp 54, boxPutDown 54, benchSit 53, benchUp 53',
      'yellow clothOffFloor': 'landHard 78, seizaBow 62, crawl 61',
      'yellow legThroughCloth':
          'fall 51, wallKickLeft 50, ladderClimb 47, kneelChildUp 45, '
          'kneelToChild 45, kneelChildTalk 44, secondHop 42, '
          'kickSideDouble 41, boxDuck 37, stoolOff 37, stoolSit 37, '
          'fallSlipGetUp 34, kneel 34, stoolIdle 32, stoolDrink 31, '
          'crawl 29, ladderClimbTop 29, stackKnockedOver 29, '
          'kickSpinHigh 25, revive 25, tableListen 25, landHard 24, '
          'fallKneesHands 23, shortDropBounce 23, benchLaugh 22, '
          'boxKnees 22, fallBuckle 22, jumpBig 22, crouchWalk 21, '
          'wallClimb 21, petAnimal 20, groundPoundFall 19, sofaFlop 19, '
          'kickHandstand 17, cheerBunnyHop 16, sadKneel 16, kickJump 15, '
          'shrineBow 15, kickHighRound 12, rideOllie_s80 12, land 11, '
          'rideOllie_s60 11, sitChair 11',
    },
  },
  'low_skirt_night': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 268, shortSpinDrop 250, limitWildWings 241, '
          'kickSpinHigh 208, kickHandstand 186, dogeza 93, fallCurlUp 93, '
          'fallSlipFeetUp 93, hatchIn 93, offBalance 93, crawl 92, '
          'boxPickUp 91, ladderClimb 90, standUp 90, doubleJump 89, '
          'wallKickLeft 89, kickKungFu 88, benchSit 87, longJump 86, '
          'benchListen 85, shrineBow 85, stackKnockedOver 85, stoolSit 85, '
          'benchUp 84, fall 84, groundPoundStart 84, poseSitBackMirror 84, '
          'fallKneesHands 83, groundPoundLand 83, partyCrawl 83, '
          'stoolIdle 83, bedGetIn 82, fallWornOut 82, landHard 82, sit 82, '
          'stoolDrink 82, kickSpinBack 81, ladderClimbTop 80, '
          'poseSitBack 80, secondHop 80, hatchOut 79, kickFront 79, '
          'kickJump 78, stoolOff 78, bedGetUp 77, kickSnap 76, runCrash 75, '
          'seizaBow 75, stackGetUp 74, benchLaugh 73, emoGrief 73, '
          'fallSlipGetUp 73, fallBuckle 72, tableListen 72, revive 71, '
          'fallThrownBack 70, minePlace 70, repairCrouch 70, '
          'groundPoundFall 69, wallKickRight 68, cheerBunnyHop 66, '
          'dramaScream 65, lie 65, sofaFlop 64, boxDuck 59, jumpBig 59, '
          'cheerFlip 58, getUp 58, jumpBigForward 57, dramaSplits 56, '
          'emoSulk 52, swimOut 52',
      'yellow clothOffFloor':
          'landHard 130, crawl 110, emoGrief 107, seizaBow 104, kneel 81, '
          'dogeza 76, fallCollapse 74, emoLoneliness 73, fallFaceFirst 69, '
          'fallKneesHands 69, fallSlipGetUp 68',
      'yellow legThroughCloth':
          'shortDropBounce 47, kneelChildTalk 43, kneelToChild 43, '
          'kneelChildUp 42, land 41, pushUp 41, boxPutDown 36, '
          'emoLoneliness 34, kneel 33, wallClimb 32, fallTripReach 29, '
          'kickHighRound 29, dramaHairToss 28, ledgeClimbUp 26, '
          'riverKnees 16, runningMan 13, kickLowFlurry 12',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 188, fallThrownBack 93, offBalance 93, bedGetIn 92, '
          'getUp 91, kickSpinHigh 91, ladderClimb 90, shortSpinDrop 90, '
          'crawl 89, stoolOff 87, benchUp 86, poseSitBackMirror 86, '
          'benchSit 85, sit 85, hatchIn 84, hatchOut 83, secondHop 83, '
          'stoolIdle 83, wallKickRight 83, stoolDrink 82, kickSpinBack 81, '
          'stackKnockedOver 81, ladderClimbTop 80, fall 79, kickKungFu 79, '
          'shortKickSpin 79, wallKickLeft 79, groundPoundStart 78, '
          'runCrash 78, stoolSit 78, pushUp 76, kickFront 75, dogeza 74, '
          'doubleJump 74, dramaSplits 73, fallSlipFeetUp 73, fallBuckle 72, '
          'kickSnap 70, seizaBow 70, wallClimb 70, groundPoundLand 67, '
          'revive 66, fallSlipGetUp 65, emoSulk 62, jumpBig 62, standUp 62, '
          'minePlace 61, longJump 58, bedGetUp 55, kickJump 55, '
          'repairCrouch 54, sofaFlop 54, landHard 53',
      'yellow clothOffFloor':
          'landHard 179, crawl 164, emoGrief 92, seizaBow 79, '
          'fallCollapse 75, dogeza 72, fallKneesHands 72, fallFaceFirst 70, '
          'emoLoneliness 63',
      'yellow legThroughCloth':
          'boxDuck 52, fallCurlUp 51, partyCrawl 51, jumpBigForward 49, '
          'stackGetUp 39, kneel 35, poseSitBack 34, boxPickUp 29, '
          'boxPutDown 29, shortDropBounce 26, kickHighRound 24, lie 23, '
          'sadKneel 21, fallWornOut 19, land 19, dramaHairToss 18, '
          'kneelChildTalk 17, kneelChildUp 11, kneelToChild 11',
    },
  },
  'low_skirt_pinstripe': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 170, dogeza 93, fallKneesHands 93, '
          'groundPoundStart 93, hatchIn 93, ladderClimbTop 93, seizaBow 93, '
          'stoolIdle 93, doubleJump 92, stackKnockedOver 92, stoolSit 92, '
          'fallCurlUp 90, secondHop 90, standUp 90, sit 89, stoolDrink 89, '
          'benchSit 88, benchUp 88, groundPoundLand 88, kickKungFu 88, '
          'offBalance 88, sofaFlop 88, crawl 87, benchListen 86, fall 86, '
          'ledgeClimbUp 86, fallSlipGetUp 85, wallKickLeft 85, revive 84, '
          'stoolOff 84, hatchOut 83, kickFront 83, partyCrawl 83, '
          'bedGetUp 82, runCrash 82, bedGetIn 81, fallBuckle 81, '
          'landHard 81, fallThrownBack 80, longJump 80, kickLowFlurry 79, '
          'boxDuck 78, fallWornOut 78, jumpBig 77, kickSnap 77, '
          'shortSpinDrop 77, poseSitBack 76, minePlace 75, getUp 74, '
          'ladderClimb 74, fallSlipFeetUp 67, kickSpinBack 67, '
          'wallKickRight 67, repairCrouch 66, shrineBow 66, benchLaugh 64, '
          'groundPoundFall 64, dramaScream 62, jumpBigForward 61, pushUp 60, '
          'stackGetUp 59, dramaSplits 57, emoGrief 56, emoSulk 56, '
          'shortDropBounce 52',
      'yellow clothOffFloor':
          'landHard 111, crawl 108, emoGrief 100, seizaBow 81, dogeza 73, '
          'fallCollapse 69, fallFaceFirst 66, kneel 64, fallKneesHands 60, '
          'emoLoneliness 58',
      'yellow legThroughCloth':
          'cheerBunnyHop 48, kickJump 48, lie 47, kneelChildTalk 42, '
          'land 41, kneelToChild 39, wallClimb 39, kneelChildUp 38, '
          'boxPickUp 36, cheerFlip 36, kneel 33, emoLoneliness 29, '
          'dramaHairToss 27, boxPutDown 21, kickSideDouble 14, '
          'runningMan 13, riverKnees 12',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 174, fallBuckle 95, seizaBow 95, crawl 94, '
          'ladderClimb 94, ladderClimbTop 92, stoolDrink 92, stoolIdle 92, '
          'stoolSit 90, wallKickLeft 90, standUp 88, fall 87, '
          'fallThrownBack 87, minePlace 87, wallKickRight 86, benchSit 85, '
          'benchUp 85, fallCurlUp 83, fallSlipFeetUp 83, jumpBig 83, '
          'kickKungFu 83, shrineBow 83, doubleJump 82, fallSlipGetUp 82, '
          'stoolOff 82, kickFront 81, fallKneesHands 80, groundPoundFall 79, '
          'hatchOut 79, kickLowFlurry 79, kickSpinBack 79, runCrash 79, '
          'hatchIn 78, secondHop 78, bedGetIn 76, getUp 76, '
          'groundPoundStart 76, kickJump 76, swimOut 76, bedGetUp 74, '
          'kickSnap 74, offBalance 74, pushUp 74, landHard 73, revive 72, '
          'groundPoundLand 71, boxDuck 70, sit 69, longJump 64, '
          'poseSitBack 63, poseSitBackMirror 62, fallWornOut 55, '
          'jumpBigForward 55, stackGetUp 55, dramaSplits 54, lie 54, '
          'wallClimb 53',
      'yellow clothOffFloor':
          'crawl 126, fallKneesHands 79, seizaBow 76, fallCollapse 72, '
          'landHard 64, fallFaceFirst 60',
      'yellow legThroughCloth':
          'partyCrawl 48, dogeza 44, stackKnockedOver 43, repairCrouch 42, '
          'kneel 41, boxPickUp 40, boxPutDown 40, shortSpinDrop 40, '
          'shortDropBounce 39, emoSulk 38, kneelChildUp 35, '
          'kneelChildTalk 34, kneelToChild 34, kickSideDouble 33, '
          'sadKneel 26, kickSpinHigh 20, ledgeClimbUp 18, dramaHairToss 16, '
          'kickHighRound 14, crouchWalk 13, sofaFlop 13, pickUp 11',
    },
  },
  'low_skirt_pleats_chains': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 148, fallBuckle 93, fallKneesHands 93, '
          'groundPoundFall 93, groundPoundStart 93, landHard 93, '
          'offBalance 93, sit 93, stoolSit 93, tableListen 93, bedGetUp 92, '
          'benchListen 92, crawl 92, doubleJump 92, dramaSplits 92, '
          'fallThrownBack 92, poseSitBack 92, seizaBow 92, standUp 92, '
          'wallKickRight 91, groundPoundLand 90, revive 90, shrineBow 90, '
          'benchLaugh 89, boxPickUp 89, emoGrief 89, kickSpinBack 89, '
          'ladderClimb 89, stoolDrink 89, dogeza 88, hatchOut 88, '
          'fallSlipFeetUp 87, hatchIn 87, kickKungFu 87, ladderClimbTop 87, '
          'stoolOff 87, emoSulk 86, jumpBig 86, runCrash 86, fallWornOut 85, '
          'fall 84, secondHop 84, shortSpinDrop 84, getUp 83, kickFront 83, '
          'longJump 83, minePlace 83, poseSitBackMirror 83, boxPutDown 82, '
          'cheerFlip 82, stackGetUp 82, bedGetIn 80, boxDuck 80, '
          'wallKickLeft 79, kickSnap 78, shortKickSpin 77, fallCurlUp 76, '
          'benchSit 74, benchUp 74, cheerBunnyHop 73, sofaFlop 71, '
          'fallSlipGetUp 70, dramaScream 69, shortDropBounce 67, '
          'partyCrawl 66, stackKnockedOver 65, kickJump 64, kickSpinHigh 53, '
          'lie 52',
      'yellow clothOffFloor':
          'crawl 136, fallKneesHands 96, landHard 87, fallSlipGetUp 82, '
          'fallBuckle 72, fallFaceFirst 64, seizaBow 61, emoGrief 60, '
          'fallCollapse 60, kneel 58',
      'yellow legThroughCloth':
          'wallClimb 39, kneel 33, repairCrouch 33, land 29, '
          'jumpBigForward 27, pushUp 22, stoolIdle 21, kneelChildTalk 20, '
          'dramaHairToss 17, kneelChildUp 11, kneelToChild 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 150, wallKickRight 94, bedGetIn 93, partyCrawl 93, '
          'bedGetUp 90, poseSitBack 89, dramaSplits 88, pushUp 87, '
          'shortSpinDrop 87, poseSitBackMirror 86, fallThrownBack 83, '
          'kickKungFu 82, revive 82, runCrash 82, fallCurlUp 81, '
          'groundPoundStart 81, hatchIn 81, hatchOut 81, kickFront 81, '
          'shortKickSpin 80, swimOut 77, getUp 76, fallSlipFeetUp 75, '
          'groundPoundLand 75, offBalance 75, jumpBigForward 74, '
          'kickSnap 74, wallKickLeft 74, lie 72, sit 72, seizaBow 70, '
          'fallWornOut 69, standUp 69, doubleJump 68, minePlace 66, '
          'dogeza 65, boxPickUp 59, stackGetUp 59, boxPutDown 58, '
          'longJump 58, land 57, benchSit 56, benchUp 56',
      'yellow clothOffFloor': 'landHard 63, fallCollapse 62, crawl 58',
      'yellow legThroughCloth':
          'repairCrouch 50, ladderClimb 46, crawl 45, kickSpinBack 44, '
          'secondHop 44, fallSlipGetUp 42, kickHighRound 40, '
          'kneelChildTalk 40, fall 39, kneel 39, landHard 39, stoolOff 39, '
          'stoolSit 39, boxDuck 37, emoSulk 35, kickLowFlurry 35, '
          'stackKnockedOver 35, stoolIdle 34, jumpBig 33, kneelChildUp 33, '
          'kneelToChild 33, shortDropBounce 33, stoolDrink 32, '
          'kickSpinHigh 29, wallClimb 29, ladderClimbTop 28, sofaFlop 28, '
          'groundPoundFall 26, benchListen 24, kickSideDouble 24, '
          'kickJump 23, limitWildWings 23, crouchWalk 22, fallBuckle 22, '
          'sadKneel 21, fallKneesHands 20, limitOverdrive 20, shrineBow 20, '
          'dramaScream 17, cheerBunnyHop 15, emoGrief 15, tableListen 15, '
          'cheerFlip 11',
    },
  },
  'low_skirt_pointed': {
    'female': {
      'red legThroughCloth':
          'shortSpinDrop 244, kickHandstand 223, kickSpinHigh 200, '
          'kickFront 178, ladderClimbTop 94, dogeza 93, kickSpinBack 92, '
          'offBalance 91, hatchIn 89, kickKungFu 89, fallCurlUp 88, '
          'hatchOut 88, stoolOff 88, pushUp 86, wallClimb 84, crawl 83, '
          'lie 83, bedGetIn 82, getUp 82, secondHop 82, seizaBow 81, '
          'fall 80, kickSnap 79, landHard 79, standUp 79, sit 77, '
          'bedGetUp 75, fallKneesHands 75, groundPoundStart 75, '
          'poseSitBackMirror 75, runCrash 73, fallBuckle 72, partyCrawl 72, '
          'doubleJump 71, fallThrownBack 68, benchSit 67, dramaSplits 67, '
          'wallKickRight 67, fallSlipFeetUp 66, jumpBigForward 64, '
          'poseSitBack 63, groundPoundLand 62, benchUp 58, boxPutDown 57, '
          'fallWornOut 55, boxPickUp 51, longJump 51, wallKickLeft 51',
      'yellow clothOffFloor':
          'landHard 188, seizaBow 136, crawl 113, emoGrief 102, '
          'fallSlipGetUp 86, dogeza 76, fallCollapse 76, kneel 74, '
          'fallFaceFirst 73, fallKneesHands 71, emoLoneliness 67, sadKneel 58',
      'yellow legThroughCloth':
          'dramaHairToss 41, kneelChildTalk 39, repairCrouch 39, '
          'fallSlipGetUp 37, ladderClimb 34, kneel 32, kneelToChild 32, '
          'kneelChildUp 31, minePlace 26, fallTripReach 24, '
          'kickHighRound 24, shortKickSpin 21, boxDuck 20, '
          'fallBellySlide 19, fallFaceFirst 18, cheerFlip 17, '
          'shortDropBounce 16, stackGetUp 16, swimOut 16, emoGrief 14, '
          'runningMan 12, stoolIdle 12, stoolDrink 11',
    },
    'male': {
      'red legThroughCloth':
          'shortSpinDrop 256, kickHandstand 177, fallWornOut 95, '
          'groundPoundLand 95, secondHop 94, sit 94, crawl 93, hatchIn 93, '
          'fallSlipFeetUp 92, doubleJump 91, bedGetUp 90, hatchOut 87, '
          'ladderClimb 85, offBalance 85, groundPoundStart 83, '
          'kickKungFu 83, boxDuck 82, fallCurlUp 82, stoolOff 82, '
          'fallThrownBack 81, kickFront 81, kickSpinHigh 81, stoolIdle 81, '
          'wallKickRight 81, benchUp 80, getUp 80, runCrash 80, '
          'stoolDrink 80, stoolSit 80, wallClimb 80, wallKickLeft 80, '
          'benchSit 79, dogeza 79, shortKickSpin 79, fall 77, landHard 74, '
          'bedGetIn 73, emoSulk 73, kickSnap 73, dramaSplits 72, '
          'kickSpinBack 71, seizaBow 71, fallSlipGetUp 68, '
          'stackKnockedOver 67, poseSitBack 65, standUp 64, '
          'ladderClimbTop 63, longJump 63, minePlace 63, revive 62, '
          'sofaFlop 61, fallBuckle 60, jumpBig 59, boxPutDown 58, '
          'groundPoundFall 56, fallKneesHands 55, boxPickUp 54',
      'yellow clothOffFloor':
          'landHard 177, crawl 166, fallKneesHands 112, emoGrief 94, '
          'seizaBow 81, fallCollapse 78, fallBuckle 77, dogeza 75, '
          'fallFaceFirst 58',
      'yellow legThroughCloth':
          'lie 52, poseSitBackMirror 51, partyCrawl 48, repairCrouch 48, '
          'kneel 43, cheerFlip 42, dramaHairToss 40, jumpBigForward 39, '
          'pushUp 37, kickHighRound 32, kneelChildTalk 32, kneelChildUp 32, '
          'kneelToChild 32, shortDropBounce 32, stackGetUp 31, kickJump 29, '
          'sadKneel 27, emoGrief 25, land 18, fallBellySlide 13, dead 12',
    },
  },
  'low_skirt_puff_flowers': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 268, shortSpinDrop 250, kickHandstand 237, '
          'kickSpinHigh 214, fallDiveOver 181, kickFront 180, fallCurlUp 93, '
          'hatchOut 93, getUp 92, landHard 92, poseSitBackMirror 92, sit 92, '
          'stoolIdle 92, dogeza 91, hatchIn 91, fall 90, fallKneesHands 90, '
          'lie 90, longJump 90, pushUp 90, crawl 89, fallThrownBack 89, '
          'kickSpinBack 89, stoolOff 89, fallSlipGetUp 88, kickKungFu 88, '
          'groundPoundStart 86, poseSitBack 86, wallClimb 85, doubleJump 84, '
          'offBalance 84, ladderClimbTop 83, standUp 82, ladderClimb 81, '
          'seizaBow 81, secondHop 80, jumpBigForward 79, repairCrouch 79, '
          'minePlace 78, kickSnap 77, fallSlipFeetUp 76, fallWornOut 76, '
          'fallBuckle 70, jumpBig 70, stoolDrink 70, partyCrawl 69, '
          'sofaFlop 69, dramaSplits 66, stoolSit 66, benchSit 63, '
          'benchUp 63, wallKickRight 63, bedGetIn 60, wallKickLeft 60, '
          'revive 59, bedGetUp 58, groundPoundFall 57, groundPoundLand 56',
      'yellow clothOffFloor':
          'landHard 135, emoGrief 121, crawl 116, seizaBow 109, '
          'fallSlipGetUp 107, dogeza 91, kneel 89, emoLoneliness 82, '
          'fallCollapse 82, fallKneesHands 77, fallFaceFirst 76',
      'yellow legThroughCloth':
          'benchListen 49, boxPutDown 49, kickHighRound 49, runCrash 49, '
          'boxPickUp 43, ledgeClimbUp 40, dramaHairToss 39, '
          'kneelChildTalk 38, kneelToChild 33, kneelChildUp 32, kneel 29, '
          'kickJump 26, fallBellySlide 25, fallTripReach 22, boxDuck 21, '
          'fallFaceFirst 20, stackGetUp 17, shortDropBounce 16, '
          'cheerFlip 14, emoGrief 13, fallCollapse 13, runningMan 12, '
          'emoSulk 11, ko 11',
    },
    'male': {
      'red legThroughCloth':
          'shortKickSpin 280, shortSpinDrop 261, kickSpinHigh 219, '
          'kickHandstand 163, ladderClimbTop 108, runCrash 96, '
          'fallThrownBack 95, groundPoundStart 95, poseSitBack 95, '
          'seizaBow 95, fallSlipFeetUp 94, ladderClimb 94, standUp 94, '
          'dogeza 92, groundPoundLand 92, minePlace 92, benchSit 90, '
          'benchUp 90, fallSlipGetUp 89, fallWornOut 89, longJump 89, '
          'crawl 84, sit 83, stackGetUp 83, offBalance 82, stoolIdle 81, '
          'doubleJump 80, fall 80, kickKungFu 80, stoolDrink 80, '
          'stoolOff 80, stoolSit 80, hatchIn 79, hatchOut 79, secondHop 79, '
          'kickFront 77, wallKickRight 77, boxPutDown 73, fallCurlUp 73, '
          'wallClimb 73, boxPickUp 72, kickSpinBack 71, dramaSplits 70, '
          'kickSnap 70, pushUp 70, emoSulk 66, kickJump 66, lie 66, '
          'poseSitBackMirror 63, stackKnockedOver 62, repairCrouch 61, '
          'getUp 60, wallKickLeft 60, revive 59, bedGetUp 58, bedGetIn 56, '
          'boxDuck 55, landHard 54',
      'yellow clothOffFloor':
          'landHard 192, crawl 165, emoGrief 108, seizaBow 87, '
          'fallCollapse 82, fallKneesHands 79, dogeza 78, fallFaceFirst 71, '
          'emoLoneliness 70, fallSlipGetUp 68, kneel 59',
      'yellow legThroughCloth':
          'sofaFlop 52, jumpBig 50, fallBuckle 49, partyCrawl 49, '
          'shortDropBounce 49, fallKneesHands 47, groundPoundFall 47, '
          'cheerFlip 41, dramaHairToss 38, kneel 35, jumpBigForward 30, '
          'kneelChildTalk 30, kneelChildUp 30, kneelToChild 30, sadKneel 30, '
          'kickHighRound 23, emoLoneliness 21, emoGrief 18, fallBellySlide 11',
    },
  },
  'low_skirt_puffball': {
    'female': {
      'red legThroughCloth':
          'breakPop 295, shortKickSpin 264, shortSpinDrop 249, '
          'kickSpinHigh 102, doubleJump 93, fallCurlUp 93, offBalance 93, '
          'benchListen 92, fall 92, fallKneesHands 92, groundPoundLand 92, '
          'seizaBow 92, benchLaugh 91, boxPutDown 91, crawl 91, '
          'groundPoundStart 91, poseSitBack 91, fallWornOut 90, hatchOut 90, '
          'stoolDrink 90, stoolOff 90, boxPickUp 89, dogeza 89, '
          'partyCrawl 89, secondHop 89, hatchIn 88, repairCrouch 88, '
          'standUp 88, groundPoundFall 87, kickKungFu 87, stoolIdle 86, '
          'fallThrownBack 85, stoolSit 85, jumpBig 84, tableListen 84, '
          'wallKickLeft 84, fallSlipGetUp 83, getUp 83, kickFront 83, '
          'runCrash 83, bedGetIn 82, fallBuckle 82, fallSlipFeetUp 82, '
          'shrineBow 82, sit 82, lie 81, revive 81, sofaFlop 81, '
          'wallKickRight 80, benchUp 79, benchSit 78, kickSnap 78, '
          'emoSulk 76, ladderClimb 76, minePlace 76, stackGetUp 76, '
          'dramaSplits 75, landHard 75, pushUp 75, poseSitBackMirror 73, '
          'ladderClimbTop 70, longJump 69, emoGrief 67, bedGetUp 65, '
          'cheerBunnyHop 64, kickHandstand 64, kickJump 60, '
          'jumpBigForward 59, kickSpinBack 59, dramaScream 53',
      'yellow clothOffFloor':
          'crawl 124, landHard 101, fallKneesHands 89, fallSlipGetUp 88, '
          'emoGrief 84, seizaBow 80, dogeza 77, kneel 77, fallFaceFirst 73, '
          'emoLoneliness 71, fallCollapse 64, fallBuckle 61',
      'yellow legThroughCloth':
          'wallClimb 50, cheerFlip 35, boxDuck 34, kneel 31, land 30, '
          'shortDropBounce 28, fallBellySlide 22, fallFaceFirst 20, '
          'dramaHairToss 18, kneelChildTalk 18, fallCollapse 13, '
          'stackKnockedOver 13',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 153, sit 94, shortSpinDrop 91, dogeza 90, '
          'offBalance 85, dramaSplits 83, kickKungFu 82, shortKickSpin 81, '
          'doubleJump 80, pushUp 80, kickFront 79, bedGetIn 78, bedGetUp 75, '
          'wallKickRight 75, kickSnap 73, runCrash 73, wallKickLeft 72, '
          'poseSitBack 71, stackGetUp 69, wallClimb 69, ladderClimb 68, '
          'groundPoundStart 66, hatchOut 65, fallThrownBack 64, '
          'fallCurlUp 63, crawl 62, fallSlipFeetUp 62, jumpBigForward 62, '
          'lie 62, longJump 62, partyCrawl 60, groundPoundLand 59, '
          'poseSitBackMirror 59, kickSpinHigh 56, landHard 55, emoSulk 54, '
          'hatchIn 54',
      'yellow clothOffFloor':
          'crawl 167, landHard 115, fallKneesHands 102, fallBuckle 88, '
          'fallFaceFirst 72, seizaBow 72, fallCollapse 66',
      'yellow legThroughCloth':
          'getUp 52, stoolOff 52, secondHop 51, repairCrouch 50, '
          'fallWornOut 49, minePlace 46, stoolIdle 45, boxPickUp 44, '
          'seizaBow 44, stoolDrink 41, shortDropBounce 39, standUp 39, '
          'kneel 38, stoolSit 37, boxPutDown 34, kneelChildTalk 31, '
          'kickSpinBack 29, benchSit 26, benchUp 26, kickHighRound 25, '
          'dramaHairToss 24, sadKneel 24, kneelChildUp 22, kneelToChild 22, '
          'kickSideDouble 15',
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
          'gestWatching 115, hammer 115, jump 115, listenNod 115, '
          'phonePickUp 115, pull 115, riverTurn 115, rogerRabbit 115, '
          'summon 115, summonShimmy 115, battleEnter 114, dramaComeHere 114, '
          'dramaHideFace 114, dramaNails 114, dramaPhone 114, '
          'dramaPresent 114, dramaWhat 114, emoDetermination 114, '
          'emoJoy 114, emoSharkRage 114, fistPump 114, fleeRun 114, '
          'gestFistChin 114, gestHipSwing 114, gestPalmTap 114, '
          'gestShyFingers 114, gestThroat 114, inspect 114, '
          'ledgeClimbUp 114, ledgeShimmyLeft 114, ledgeShimmyRight 114, '
          'openChest 114, standCrossedRock 114, swagArmChop 114, '
          'swagShades 114, swimOut 114, talkWhisper 114, bounce 113, '
          'dramaLaugh 113, emoNostalgia 113, emoShame 113, gestBeckon 113, '
          'gestSnapStick 113, gestThumbsUp 113, kneelToChild 113, '
          'limitSteelRush 113, phoneTalk 113, pickUp 113, poseArmOnHead 113, '
          'runStop 113, swagFistPoint 113, swagFoldAway 113, talkArgue 113, '
          'berserk 112, cheer 112, cheerBigLeap 112, cheerFlip 112, '
          'cheerHeelJump 112, counterBeckon 112, counterHand 112, '
          'counterStand 112, emoExcitement 112, emoShock 112, '
          'fallBuckle 112, fieldWings 112, ladderClimbTop 112, lean 112, '
          'poseHemKickMirror 112, riverSpell 112, startled 112, '
          'swagCollar 112, talkCalm 112, talkExcited 112, victoryMic 112, '
          'walkCool 112, doorOpen 111, dramaHandPlay 111, emoGlower 111, '
          'fallFaceFirst 111, revive 111, riverSway 111, sit 111, '
          'stackGetUp 111, standEasy 111, stoolSit 111, doorPull 110, '
          'emoPanic 110, emoPout 110, emoWonder 110, fieldSway 110, '
          'headbang 110, heal 110, kneelChildUp 110, nodRoll 110, '
          'nodSway 110, shortKickSpin 110, shortKissKick 110, smurf 110, '
          'stackWalk 110, standArmsCrossed 110, swagArmsUp 110, sway 110, '
          'swimForward 110, walkBouncy 110, boxIdle 109, cheerFists 109, '
          'cheerFloatHop 109, dramaHips 109, idleBounce 109, '
          'listenDoubt 109, phoneTalkLeft 109, standCheckWatch 109, '
          'throwWindup 109, fieldKnees 108, kickJump 108, petAnimal 108, '
          'phoneHangUpLeft 108, phoneListenLeft 108, phonePickUpLeft 108, '
          'poseBelt 108, swagTense 108, dramaScream 107, elderIdle 107, '
          'maskFeet 107, standFromChair 107, cheerWideJump 106, '
          'cookStove 106, emoDrained 106, ko 106, ladderClimb 106, '
          'posePower 106, runCrash 106, shortWideRock 106, wallClimb 106, '
          'battleIdleHigh 105, boxJab 105, boxPickUp 105, defendMagic 105, '
          'emoBoredom 105, emoHaggard 105, hatchIn 105, mixGroove 105, '
          'oldSchoolShake 105, partyHeadHands 105, poisoned 105, '
          'poseArmOnHeadMirror 105, sweep 105, victoryClap 105, '
          'walkPunch 105, cheerWaveHop 104, emoContentment 104, '
          'emoGrubby 104, emoMischief 104, energyChest 104, energyMouth 104, '
          'kneel 104, partyCheer 104, partySharp 104, partyStageSing 104, '
          'sadKneel 104, shortLeanBack 104, sitChair 104, strafeRight 104, '
          'swagHopOut 104, swordStance 104, cheerOneArm 103, '
          'energyBlast 103, houseParty 103, limitStarfall 103, mixWings 103, '
          'shiverCold 103, shortDropBounce 103, shortElbowFrame 103, '
          'shortHipHitch 103, shortHipSway 103, special 103, stance 103, '
          'strafeLeft 103, swagHighStep 103, teeterFront 103, attack 102, '
          'castMagic 102, emoFlirtyWink 102, energyFinger 102, '
          'fallBackSplash 102, hatchOut 102, kickLowFlurry 102, '
          'lookDownEdge 102, partyStomp 102, poseHandsBehindHead 102, '
          'ridePush_b36 102, ridePush_b42 102, ridePush_b47 102, '
          'ridePush_b51 102, shortCrossKick 102, shortSpinDrop 102, '
          'stomp 102, stunned 102, teeterBack 102, useItem 102, '
          'walkStomp 102, wrenchStand 102, battleIdle 101, '
          'cheerBunnyHop 101, fallBellySlide 101, gearStance 101, hit 101, '
          'hitHeavy 101, hurt 101, kickPunt 101, knockedBack 101, '
          'limitOverdrive 101, runningMan 101, saikeirei 101, stepBack 101, '
          'stepForward 101, throwItem 101, emoPain 100, energyCharge 100, '
          'energyHand 100, energyRecoil 100, limitWildWings 100, emoRage 99, '
          'fallCollapse 99, groundPoundLand 99, partyWide 99, '
          'phoneHangUp 99, rideCruise_s30 99, rideCruise_s34 99, roboCop 99, '
          'crouchWalk 98, emoStrain 98, rideStand_b47 97, emoAdoration 96, '
          'energyHold 95, stoolOff 95, fallTripReach 94, fallCurlUp 93, '
          'poseWallLeanMirror 92, kickSpinBack 90, fallSlipFeetUp 89, '
          'fallThrownBack 89, poseSitBackMirror 89, crawl 88, '
          'dramaSplits 88, ridePush 87, ridePush_s30 87, ridePush_s34 87, '
          'ridePush_s40 87, ridePush_s60 87, ridePush_s80 87, offBalance 86, '
          'swimUnder 82, doubleJump 80, fallKneesHands 80, wallKickRight 80, '
          'dogeza 79, groundPoundStart 79, kickSideDouble 79, '
          'jumpBigForward 78, secondHop 78, seizaBow 77, stoolIdle 77, '
          'fall 75, kickHighRound 75, fallWornOut 73, stoolDrink 73, '
          'benchListen 72, bedGetUp 70, fallSlipGetUp 70, landHard 70, '
          'wallKickLeft 68, shrineBow 66, benchLaugh 63, partyCrawl 63, '
          'bedGetIn 62, pushUp 62, poseSitBack 61, emoGrief 60, '
          'repairCrouch 59, groundPoundFall 54, swimIdle 51',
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
          'walkPocket 128, bizMarkie 127, fila 127, phonePickUpLeft 127, '
          'poseHemKick 127, binocularsLook 126, doorOpen 126, '
          'phoneHangUpLeft 126, run 126, dodgeStep 125, gogoElbows 125, '
          'gogoSwing 125, riverSweep 125, cabbagePatch 124, '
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
          'phoneTalk 115, pickUp 115, revive 115, stackGetUp 115, '
          'talkCalm 115, bounce 114, butterflyB 114, dramaHideFace 114, '
          'emoDetermination 114, emoPanic 114, emoShame 114, fleeRun 114, '
          'gestPerfect 114, idleRap 114, kneelChildUp 114, '
          'ladderClimbTop 114, nodPoint 114, partyMachine 114, '
          'poseHemKickMirror 114, pull 114, rap 114, swagCollar 114, '
          'swagFistPoint 114, swagFoldAway 114, swagShades 114, '
          'talkArgue 114, tomAndJerry 114, victoryRap 114, '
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
          'maskFeet 112, phoneTalkLeft 112, shortKissKick 112, sit 112, '
          'swagArmChop 112, swagTense 112, chainBlock 111, cheerFists 111, '
          'cheerWideJump 111, cookStove 111, dramaPhone 111, '
          'emoExcitement 111, heal 111, ko 111, mixGroove 111, nodSway 111, '
          'phoneListenLeft 111, riverSway 111, runCrash 111, '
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
          'phoneHangUp 103, stackNearMiss 103, wallClimb 103, '
          'groundPoundLand 102, kickSideDouble 102, phonePickUp 102, '
          'rideOllie_s34 102, rideStand_b42 101, emoRage 100, '
          'energyFire 100, poseHipLookAside 100, poseWallLeanMirror 100, '
          'roboCop 100, shortHipHitch 100, wallKickRight 100, emoPain 99, '
          'poseHandInHairMirror 99, poseHoldElbow 99, boxKnees 98, '
          'fallKneesHands 98, emoStrain 97, fallBellySlide 97, '
          'posePowerMirror 97, crouchWalk 95, fallThrownBack 95, '
          'poseSitBackMirror 95, fallCurlUp 94, riverTwist 94, '
          'emoAdoration 93, minePlace 93, partyCrawl 93, boxDuck 92, '
          'ladderClimb 92, pushUp 92, seizaBow 92, offBalance 90, '
          'repairCrouch 89, fall 88, bartTwo 85, groundPoundStart 84, '
          'doubleJump 83, fallWornOut 83, secondHop 82, crawl 80, '
          'dramaSplits 79, dogeza 77, kickSnap 77, kickSpinBack 77, '
          'fallSlipFeetUp 74, poseSitBack 74, wallKickLeft 74, '
          'fallDespair 69, emoSulk 68, kickHighRound 60, stoolIdle 59',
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
  'low_skirt_school': {
    'female': {
      'red legThroughCloth':
          'dramaCartwheel 320, kickHandstand 230, kickSpinHigh 218, '
          'fallDiveOver 210, skyDive 187, kickFront 142, fallCurlUp 93, '
          'bedGetIn 91, offBalance 90, boxPickUp 89, boxPutDown 89, '
          'longJump 89, pushUp 89, bedGetUp 87, jumpBigForward 86, '
          'kickKungFu 85, hatchIn 83, fallSlipFeetUp 82, hatchOut 82, '
          'dogeza 81, kickSnap 81, fallThrownBack 77, lie 75, '
          'shortSpinDrop 75, wallKickRight 75, groundPoundLand 74, '
          'kickSpinBack 74, wallKickLeft 73, partyCrawl 70, '
          'ladderClimbTop 69, stackGetUp 69, doubleJump 66, getUp 66, '
          'crawl 65, groundPoundStart 64, wallClimb 64, fallWornOut 62, '
          'ladderClimb 57, benchSit 56, benchUp 56, dramaSplits 56, '
          'runCrash 56, stoolOff 53',
      'yellow clothOffFloor':
          'landHard 147, seizaBow 129, dogeza 112, emoGrief 111, '
          'fallCollapse 99, sadKneel 92, crawl 88, kneel 79, '
          'fallFaceFirst 77, fallSlipGetUp 75, emoLoneliness 72, '
          'partyCrawl 65, fallKneesHands 57',
      'yellow legThroughCloth':
          'minePlace 44, poseSitBack 43, poseSitBackMirror 41, seizaBow 41, '
          'dramaHairToss 40, repairCrouch 40, sit 39, standUp 38, '
          'shortKickSpin 35, swimOut 35, fallSlipGetUp 32, fieldKnees 32, '
          'kneel 32, landHard 32, kickLowFlurry 27, kneelChildTalk 27, '
          'kickHighRound 26, kneelChildUp 25, kneelToChild 25, kickJump 24, '
          'emoGrief 23, runningMan 23, dead 20, fallBellySlide 20, '
          'ledgeClimbUp 20, sadKneel 18, fall 17, fallFaceFirst 16, '
          'fallTripReach 15, boxKnees 14, kickPunt 12, kickSideDouble 11',
    },
    'male': {
      'red legThroughCloth':
          'dramaCartwheel 326, shortSpinDrop 264, kickHandstand 234, '
          'kickSpinHigh 224, fallDiveOver 221, skyDive 199, kickFront 145, '
          'fallThrownBack 96, fall 95, fallSlipFeetUp 95, '
          'groundPoundLand 95, fallCurlUp 93, getUp 93, groundPoundStart 93, '
          'runCrash 93, sit 93, bedGetIn 92, doubleJump 92, fallWornOut 91, '
          'kickKungFu 91, poseSitBack 91, offBalance 90, ladderClimbTop 88, '
          'bedGetUp 87, boxDuck 86, longJump 83, fallSlipGetUp 81, '
          'repairCrouch 80, minePlace 77, stackGetUp 77, kickSnap 76, '
          'kickSpinBack 76, partyCrawl 75, kickLowFlurry 73, wallClimb 71, '
          'wallKickLeft 71, hatchOut 69, landHard 69, wallKickRight 69, '
          'hatchIn 67',
      'yellow clothOffFloor':
          'seizaBow 120, emoGrief 111, landHard 108, crawl 104, '
          'fallCollapse 100, dogeza 86, kneel 75, emoLoneliness 74, '
          'fallSlipGetUp 74, fallFaceFirst 68, fallKneesHands 68, '
          'partyCrawl 67, sadKneel 67',
      'yellow legThroughCloth':
          'dramaHairToss 51, dramaSplits 51, ladderClimb 51, pushUp 50, '
          'boxPickUp 45, boxPutDown 44, seizaBow 44, emoGrief 42, dogeza 39, '
          'kneel 39, sadKneel 39, jumpBigForward 36, fallTripReach 35, '
          'kneelChildUp 34, kneelToChild 34, kneelChildTalk 31, '
          'poseSitBackMirror 31, shortKickSpin 31, cheerFlip 29, lie 28, '
          'crawl 20, walkPunch 20, kickJump 19, benchSit 18, benchUp 18, '
          'secondHop 18, breakCross 16, houseParty 16, kickSideDouble 16, '
          'runningMan 16, alleyStrut 14, fallFaceFirst 14, standUp 14, '
          'riverTurn 13, fieldKnees 12, grenadeThrow 12, shortHipHitch 11, '
          'sofaSlump 11',
    },
  },
  'low_skirt_scrubber': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 175, shrineBow 93, fallCurlUp 92, ladderClimb 92, '
          'shortSpinDrop 92, stoolDrink 92, stoolIdle 92, stoolOff 92, '
          'benchSit 91, benchUp 91, hatchIn 91, hatchOut 91, landHard 91, '
          'offBalance 91, partyCrawl 91, crawl 90, poseSitBackMirror 90, '
          'seizaBow 90, fall 89, fallWornOut 89, stoolSit 89, '
          'wallKickLeft 89, fallThrownBack 88, kickKungFu 88, '
          'benchListen 87, groundPoundStart 87, runCrash 87, emoSulk 85, '
          'stackKnockedOver 85, wallKickRight 85, bedGetIn 84, longJump 84, '
          'sit 84, fallBuckle 83, fallKneesHands 83, groundPoundLand 82, '
          'poseSitBack 82, boxDuck 81, boxPickUp 81, kickFront 81, '
          'kickJump 80, kickSpinBack 80, standUp 80, minePlace 79, '
          'boxPutDown 78, dogeza 78, doubleJump 78, groundPoundFall 78, '
          'kickSnap 77, fallSlipFeetUp 76, tableListen 76, getUp 75, '
          'secondHop 75, fallSlipGetUp 74, dramaScream 73, revive 73, '
          'bedGetUp 72, benchLaugh 72, fallTripReach 72, shortKickSpin 72, '
          'ladderClimbTop 70, jumpBigForward 69, stackGetUp 68, emoGrief 67, '
          'jumpBig 66, shortDropBounce 64, dramaSplits 63, repairCrouch 61, '
          'cheerBunnyHop 58, cheerFlip 58, lie 56, sofaFlop 56, tableTalk 53',
      'yellow clothOffFloor':
          'crawl 120, landHard 113, fallSlipGetUp 96, emoGrief 87, '
          'seizaBow 79, fallKneesHands 74, fallFaceFirst 72, '
          'fallCollapse 67, kneel 67, dogeza 60, emoLoneliness 60',
      'yellow legThroughCloth':
          'wallClimb 47, land 42, benchTalk 40, petAnimal 33, kneel 32, '
          'pushUp 29, kickLowFlurry 27, openChest 26, kickSpinHigh 21, '
          'kneelChildTalk 19, dramaHairToss 16, kneelChildUp 13, '
          'kneelToChild 13, riverKnees 13',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 178, wallKickLeft 86, fallCurlUp 84, '
          'fallKneesHands 84, jumpBig 84, shortSpinDrop 84, partyCrawl 82, '
          'seizaBow 82, stoolIdle 82, fall 81, kickKungFu 81, '
          'wallKickRight 80, pushUp 79, stoolSit 79, kickFront 78, '
          'fallWornOut 77, groundPoundStart 77, hatchIn 77, revive 77, '
          'sofaFlop 77, runCrash 76, shortKickSpin 76, stackGetUp 76, '
          'bedGetUp 75, benchListen 75, dramaSplits 75, kickSnap 73, '
          'shrineBow 73, groundPoundLand 72, longJump 72, minePlace 72, '
          'crawl 70, ladderClimb 70, poseSitBack 70, getUp 69, lie 69, '
          'fallThrownBack 68, standUp 68, bedGetIn 67, offBalance 67, '
          'poseSitBackMirror 67, benchSit 65, stoolDrink 65, '
          'groundPoundFall 64, hatchOut 63, benchUp 61, fallSlipFeetUp 55, '
          'shortDropBounce 55, doubleJump 54, dramaScream 54, '
          'fallSlipGetUp 53, kickSpinBack 53',
      'yellow clothOffFloor':
          'crawl 147, landHard 100, dogeza 98, fallKneesHands 97, '
          'fallCollapse 69, fallBuckle 62',
      'yellow legThroughCloth':
          'sit 51, wallClimb 51, repairCrouch 48, boxPickUp 47, '
          'boxPutDown 47, dogeza 42, kneel 40, kneelChildTalk 40, '
          'kneelChildUp 36, kneelToChild 36, ladderClimbTop 36, boxDuck 35, '
          'secondHop 34, kickSideDouble 30, stoolOff 30, kickLowFlurry 27, '
          'sadKneel 26, kickSpinHigh 25, emoSulk 21, jumpBigForward 20, '
          'landHard 20, stackKnockedOver 19, fallBuckle 17, crouchWalk 16, '
          'dramaHairToss 16, pickUp 15, ledgeClimbUp 12',
    },
  },
  'low_skirt_shimmer': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 178, fall 93, tableListen 93, shortSpinDrop 92, '
          'standUp 92, stoolDrink 92, stoolIdle 92, stoolOff 92, '
          'wallKickLeft 92, seizaBow 91, sit 91, benchSit 90, benchUp 90, '
          'fallThrownBack 90, shrineBow 90, stoolSit 90, crawl 89, '
          'fallKneesHands 89, fallWornOut 89, groundPoundStart 89, '
          'hatchOut 88, offBalance 88, secondHop 87, benchListen 86, '
          'fallBuckle 86, fallCurlUp 86, kickKungFu 86, fallSlipGetUp 85, '
          'ladderClimbTop 85, runCrash 85, groundPoundLand 84, boxDuck 83, '
          'doubleJump 83, hatchIn 83, kickJump 82, landHard 82, bedGetIn 81, '
          'fallTripReach 79, sofaFlop 79, kickSpinBack 78, ladderClimb 78, '
          'longJump 78, emoSulk 77, kickFront 77, groundPoundFall 76, '
          'kickSnap 75, revive 75, bedGetUp 74, wallKickRight 74, dogeza 73, '
          'emoGrief 73, jumpBig 73, lie 71, stackGetUp 71, dramaScream 70, '
          'cheerFlip 68, partyCrawl 68, fallSlipFeetUp 67, minePlace 67, '
          'dramaSplits 66, benchLaugh 65, stackKnockedOver 64, '
          'cheerBunnyHop 61, shortDropBounce 56, jumpBigForward 55, '
          'boxPickUp 54, boxPutDown 54, repairCrouch 53, land 52',
      'yellow clothOffFloor':
          'crawl 125, landHard 113, fallKneesHands 79, emoGrief 77, '
          'seizaBow 75, fallSlipGetUp 73, fallCollapse 67, fallFaceFirst 67, '
          'kneel 64, dogeza 62, emoLoneliness 58',
      'yellow legThroughCloth':
          'pushUp 46, getUp 37, kickLowFlurry 35, kneel 33, wallClimb 28, '
          'swimOut 25, openChest 23, kneelChildTalk 20, dramaHairToss 16, '
          'kneelToChild 15, kneelChildUp 14, runningMan 14, '
          'kickSideDouble 12, shortKickSpin 12, fallDiveOver 11, '
          'riverKnees 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 181, dramaSplits 93, bedGetUp 91, bedGetIn 89, '
          'partyCrawl 87, runCrash 86, minePlace 85, fallThrownBack 83, '
          'stackGetUp 83, lie 82, pushUp 82, kickKungFu 79, '
          'kickLowFlurry 79, boxPickUp 77, boxPutDown 77, poseSitBack 77, '
          'kickFront 75, poseSitBackMirror 75, groundPoundStart 73, '
          'hatchIn 70, hatchOut 70, kickSnap 70, fallCurlUp 69, getUp 68, '
          'shortSpinDrop 66, fallSlipFeetUp 64, groundPoundLand 64, '
          'offBalance 64, sit 61, seizaBow 58, fallWornOut 57, '
          'shortDropBounce 57, standUp 57, doubleJump 56, fall 55, dogeza 53',
      'yellow clothOffFloor':
          'crawl 171, fallKneesHands 107, dogeza 106, landHard 98, '
          'seizaBow 89, fallBuckle 75, fallCollapse 68',
      'yellow legThroughCloth':
          'longJump 50, repairCrouch 49, wallClimb 45, wallKickLeft 42, '
          'benchSit 41, benchUp 41, secondHop 40, wallKickRight 40, '
          'jumpBigForward 39, kneelChildTalk 38, kneelToChild 37, '
          'kneelChildUp 36, ladderClimb 36, kickSideDouble 35, kneel 28, '
          'fallSlipGetUp 24, stoolOff 24, emoSulk 22, stoolSit 22, '
          'limitOverdrive 21, limitWildWings 21, stoolIdle 21, boxDuck 19, '
          'kickSpinHigh 19, stoolDrink 19, landHard 17, ledgeClimbUp 17, '
          'crawl 16, crouchWalk 16, emoGrief 15, kickHighRound 15, '
          'revive 14, ladderClimbTop 12, fallTripReach 11, '
          'groundPoundFall 11, kickJump 11, sadKneel 11',
    },
  },
  'low_skirt_shirt_cord': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 268, shortSpinDrop 250, limitWildWings 239, '
          'kickHandstand 186, fallSlipFeetUp 93, fallSlipGetUp 93, '
          'offBalance 93, secondHop 92, standUp 92, stoolOff 92, hatchIn 91, '
          'hatchOut 91, kickSpinBack 91, kickSpinHigh 91, crawl 90, '
          'dogeza 90, fall 90, groundPoundStart 90, longJump 90, '
          'ladderClimb 89, kickKungFu 88, repairCrouch 87, '
          'poseSitBackMirror 86, shrineBow 86, getUp 85, groundPoundLand 84, '
          'benchListen 83, emoGrief 82, fallWornOut 82, sit 82, '
          'boxPickUp 81, wallKickLeft 81, bedGetUp 80, kickFront 79, '
          'kickJump 79, fallCurlUp 78, ladderClimbTop 78, partyCrawl 78, '
          'seizaBow 78, fallThrownBack 77, stoolDrink 77, doubleJump 76, '
          'kickSnap 76, revive 76, bedGetIn 74, fallKneesHands 74, '
          'cheerBunnyHop 73, poseSitBack 73, wallKickRight 73, runCrash 71, '
          'sofaFlop 71, stackGetUp 71, stackKnockedOver 71, stoolSit 71, '
          'benchLaugh 70, minePlace 70, fallBuckle 69, groundPoundFall 69, '
          'landHard 69, tableListen 67, wallClimb 67, benchSit 66, '
          'benchUp 66, boxDuck 63, emoSulk 62, dramaScream 57, jumpBig 57, '
          'dramaSplits 56, stoolIdle 56, cheerFlip 55, lie 54, '
          'jumpBigForward 53, swimOut 51',
      'yellow clothOffFloor':
          'landHard 130, seizaBow 116, crawl 108, emoGrief 104, kneel 77, '
          'fallCollapse 75, dogeza 71, emoLoneliness 70, fallKneesHands 69, '
          'fallFaceFirst 68, fallSlipGetUp 68',
      'yellow legThroughCloth':
          'shortDropBounce 46, kneelChildTalk 42, kneelChildUp 42, '
          'kneelToChild 42, pushUp 41, land 36, emoLoneliness 34, kneel 33, '
          'boxPutDown 31, dramaHairToss 28, fallTripReach 28, '
          'ledgeClimbUp 25, kickLowFlurry 16, riverKnees 14, runningMan 13, '
          'kickPunt 12',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 187, fallThrownBack 95, getUp 95, hatchIn 95, '
          'hatchOut 95, ladderClimb 95, stoolOff 95, ladderClimbTop 94, '
          'crawl 92, benchUp 90, kickSpinHigh 90, shortSpinDrop 90, '
          'benchSit 89, offBalance 89, stackKnockedOver 85, wallKickLeft 85, '
          'secondHop 84, fall 83, sit 83, groundPoundStart 81, runCrash 81, '
          'stoolIdle 81, stoolSit 81, stoolDrink 80, groundPoundLand 79, '
          'kickKungFu 79, wallKickRight 79, shortKickSpin 78, fallBuckle 77, '
          'pushUp 77, doubleJump 76, kickFront 75, landHard 75, '
          'wallClimb 75, fallSlipFeetUp 73, jumpBig 73, seizaBow 72, '
          'fallSlipGetUp 70, kickSnap 70, kickSpinBack 67, revive 66, '
          'bedGetIn 61, poseSitBackMirror 60, longJump 59, partyCrawl 59, '
          'emoSulk 58, kickJump 58, minePlace 58, sofaFlop 56, standUp 53',
      'yellow clothOffFloor':
          'crawl 163, landHard 108, emoGrief 89, fallCollapse 76, '
          'seizaBow 76, fallKneesHands 71, dogeza 68, fallFaceFirst 63, '
          'emoLoneliness 60',
      'yellow legThroughCloth':
          'bedGetUp 52, fallCurlUp 52, repairCrouch 44, boxDuck 42, '
          'dramaSplits 40, kneel 37, dogeza 33, jumpBigForward 29, '
          'boxPickUp 27, boxPutDown 27, groundPoundFall 27, stackGetUp 26, '
          'shortDropBounce 24, lie 23, sadKneel 22, fallWornOut 20, land 20, '
          'dramaHairToss 18, kickHighRound 17, kneelChildTalk 17, '
          'poseSitBack 13, kneelChildUp 12, kneelToChild 12',
    },
  },
  'low_skirt_shirt_rainbow': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 271, shortSpinDrop 252, kickHandstand 238, '
          'kickSpinHigh 209, kickFront 169, fallCurlUp 92, lie 92, '
          'stoolOff 92, dogeza 91, secondHop 91, kickSpinBack 90, '
          'longJump 90, getUp 89, kickKungFu 89, kickJump 85, doubleJump 84, '
          'poseSitBackMirror 84, fallThrownBack 83, hatchOut 83, '
          'ladderClimb 83, landHard 83, partyCrawl 83, fallKneesHands 82, '
          'hatchIn 82, pushUp 81, bedGetIn 80, fall 80, wallClimb 80, '
          'bedGetUp 79, crawl 79, kickSnap 77, wallKickLeft 76, '
          'fallSlipGetUp 75, groundPoundLand 75, offBalance 74, '
          'stoolIdle 74, wallKickRight 74, fallBuckle 71, sit 71, '
          'groundPoundStart 70, standUp 70, stoolDrink 70, repairCrouch 69, '
          'ladderClimbTop 67, stoolSit 67, jumpBigForward 66, boxDuck 65, '
          'runCrash 65, seizaBow 64, fallWornOut 61, fallSlipFeetUp 60, '
          'stackKnockedOver 58, benchUp 57, benchSit 56, poseSitBack 55, '
          'groundPoundFall 54, minePlace 54, boxPickUp 53, revive 53, '
          'swimOut 53, emoSulk 52, sofaFlop 52, benchListen 51, jumpBig 51',
      'yellow clothOffFloor':
          'landHard 143, seizaBow 128, emoGrief 113, crawl 107, '
          'fallSlipGetUp 88, kneel 83, dogeza 78, fallFaceFirst 78, '
          'emoLoneliness 76, fallCollapse 76, fallKneesHands 66',
      'yellow legThroughCloth':
          'kickHighRound 48, dramaSplits 47, benchLaugh 46, stackGetUp 44, '
          'dramaHairToss 39, kneelChildTalk 39, kneelChildUp 37, '
          'kneelToChild 37, ledgeClimbUp 32, kneel 30, boxPutDown 23, '
          'shortDropBounce 23, fallTripReach 22, emoGrief 15, cheerFlip 13, '
          'riverKnees 13, runningMan 13',
    },
    'male': {
      'red legThroughCloth':
          'shortKickSpin 277, shortSpinDrop 261, kickHandstand 188, fall 95, '
          'fallCurlUp 95, offBalance 95, runCrash 95, seizaBow 95, sit 95, '
          'doubleJump 94, fallSlipGetUp 94, hatchIn 93, bedGetUp 92, '
          'dogeza 91, hatchOut 91, kickSpinHigh 91, groundPoundStart 90, '
          'crawl 89, ladderClimb 89, ladderClimbTop 86, stoolOff 86, '
          'fallThrownBack 83, bedGetIn 82, fallSlipFeetUp 82, stoolDrink 81, '
          'boxDuck 80, stackKnockedOver 80, stoolIdle 80, kickJump 79, '
          'kickKungFu 79, dramaSplits 78, pushUp 78, stoolSit 78, '
          'wallClimb 78, kickFront 77, wallKickLeft 77, benchSit 76, '
          'benchUp 76, secondHop 76, wallKickRight 75, getUp 73, '
          'groundPoundLand 73, landHard 73, poseSitBackMirror 73, '
          'kickSnap 70, emoSulk 69, fallWornOut 69, kickSpinBack 68, '
          'minePlace 68, standUp 68, poseSitBack 67, boxPickUp 64, '
          'longJump 64, boxPutDown 62, fallBuckle 62, revive 62, '
          'repairCrouch 61, jumpBig 60, lie 60, sofaFlop 59',
      'yellow clothOffFloor':
          'crawl 163, landHard 123, emoGrief 99, seizaBow 82, '
          'fallCollapse 77, dogeza 71, fallKneesHands 70, fallFaceFirst 68, '
          'emoLoneliness 64',
      'yellow legThroughCloth':
          'fallKneesHands 48, stackGetUp 48, groundPoundFall 47, '
          'partyCrawl 45, shortDropBounce 43, cheerFlip 40, '
          'dramaHairToss 37, jumpBigForward 37, kneel 37, kneelChildUp 30, '
          'sadKneel 29, kneelToChild 26, kickHighRound 25, '
          'kneelChildTalk 25, emoLoneliness 24, emoGrief 22, land 18',
    },
  },
  'low_skirt_sun': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 261, shortSpinDrop 247, fallDiveOver 230, '
          'kickHandstand 221, kickSpinHigh 219, kickFront 174, skyDive 173, '
          'turnRight 168, ladderClimbTop 95, crawl 93, landHard 93, '
          'bedGetIn 91, fallKneesHands 90, groundPoundLand 90, secondHop 90, '
          'hatchIn 86, longJump 86, wallClimb 86, jumpBig 85, bedGetUp 84, '
          'doubleJump 84, fallSlipFeetUp 84, fall 83, groundPoundStart 81, '
          'kickKungFu 81, kickSpinBack 81, ladderClimb 81, '
          'stackKnockedOver 81, wallKickRight 81, fallCurlUp 78, '
          'stoolSit 77, hatchOut 76, lie 75, stoolDrink 75, dogeza 74, '
          'kickSnap 74, seizaBow 74, stoolIdle 72, fallSlipGetUp 71, '
          'stoolOff 71, dramaSplits 69, offBalance 69, partyCrawl 65, '
          'poseSitBackMirror 65, fallThrownBack 64, shrineBow 64, '
          'shortDropBounce 63, fallBuckle 62, jumpBigForward 62, pushUp 62, '
          'fallWornOut 61, wallKickLeft 61, benchSit 60, benchUp 60, '
          'runCrash 60, stackGetUp 60, minePlace 59, getUp 57, '
          'boxPutDown 54, emoGrief 54, boxPickUp 53, fallTripReach 52',
      'yellow clothOffFloor':
          'seizaBow 142, landHard 125, emoGrief 119, dogeza 115, '
          'fallSlipGetUp 90, fallCollapse 87, kneel 82, emoLoneliness 73, '
          'sadKneel 61, partyCrawl 57',
      'yellow legThroughCloth':
          'poseSitBack 50, repairCrouch 50, sit 48, standUp 48, '
          'cheerBunnyHop 47, swimOut 43, standFromChair 37, '
          'kickLowFlurry 36, kneelChildUp 36, fallCollapse 35, '
          'fallDespair 34, kneel 32, kneelChildTalk 31, dramaScream 30, '
          'dramaHairToss 29, emoSulk 29, sadKneel 29, emoLoneliness 27, '
          'kneelToChild 27, boxKnees 25, dead 25, fallBellySlide 24, '
          'fallFaceFirst 24, bowDeep 22, kickJump 20, ko 20, revive 20, '
          'kickSideDouble 18, sitChair 18, kickPunt 16, fieldKnees 13, '
          'maskFeetB 13, sofaSlump 12',
    },
    'male': {
      'red legThroughCloth':
          'shortKickSpin 272, shortSpinDrop 259, kickHandstand 250, '
          'kickSpinHigh 226, kickFront 174, dramaCartwheel 115, '
          'wallClimb 98, wallKickLeft 96, wallKickRight 95, dramaSplits 88, '
          'landHard 87, bedGetUp 85, offBalance 82, hatchIn 79, hatchOut 79, '
          'boxPickUp 77, boxPutDown 77, partyCrawl 77, kickKungFu 73, '
          'bedGetIn 72, poseSitBack 72, poseSitBackMirror 71, '
          'repairCrouch 71, fallThrownBack 70, getUp 70, fallCurlUp 69, '
          'sit 69, fallSlipFeetUp 67, groundPoundStart 67, kickSnap 66, '
          'lie 66, seizaBow 66, standUp 66, doubleJump 65, minePlace 65, '
          'fallWornOut 64, runCrash 64, shortDropBounce 64, stackGetUp 64, '
          'dogeza 63, kickSpinBack 63, ladderClimb 63, groundPoundLand 61, '
          'fall 60, longJump 60, crawl 58, jumpBigForward 57, benchSit 55, '
          'benchUp 55, pushUp 54',
      'yellow clothOffFloor':
          'seizaBow 132, landHard 117, dogeza 94, emoGrief 94, '
          'fallCollapse 88, emoLoneliness 70, fallSlipGetUp 64, '
          'fallFaceFirst 62, kneel 61',
      'yellow legThroughCloth':
          'secondHop 51, emoSulk 50, boxDuck 43, stoolOff 43, kneel 41, '
          'stoolSit 40, fallTripReach 37, stoolIdle 37, emoGrief 36, '
          'fallSlipGetUp 34, ladderClimbTop 34, stoolDrink 34, sadKneel 33, '
          'cheerFlip 24, fallCollapse 24, fallDespair 22, kickJump 22, '
          'fallKneesHands 20, swimOut 19, dramaHairToss 17, '
          'kickLowFlurry 15, dramaScream 14, fallFaceFirst 13',
    },
  },
  'low_skirt_tartan_rings': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 152, crawl 93, dogeza 93, fallSlipFeetUp 93, '
          'groundPoundLand 93, ladderClimb 93, ladderClimbTop 93, '
          'runCrash 93, seizaBow 93, tableListen 93, benchLaugh 92, '
          'dramaSplits 92, fallBuckle 92, landHard 92, doubleJump 91, '
          'fallThrownBack 91, groundPoundStart 91, hatchOut 91, '
          'offBalance 91, shortSpinDrop 91, sit 91, standUp 91, '
          'boxPickUp 90, fallWornOut 90, getUp 90, hatchIn 90, revive 90, '
          'sofaFlop 90, fallSlipGetUp 89, stoolDrink 89, minePlace 88, '
          'fallCurlUp 87, kickKungFu 87, secondHop 87, stoolSit 87, fall 85, '
          'boxPutDown 84, jumpBig 83, stackGetUp 83, wallKickLeft 83, '
          'wallKickRight 83, bedGetIn 82, groundPoundFall 82, '
          'poseSitBack 82, kickFront 81, shrineBow 81, boxDuck 80, '
          'poseSitBackMirror 80, emoSulk 79, benchSit 78, benchUp 78, '
          'swimOut 78, kickSnap 77, kickSpinBack 77, lie 77, bedGetUp 75, '
          'shortKickSpin 75, benchListen 74, emoGrief 74, fallKneesHands 73, '
          'tableTalk 72, longJump 70, partyCrawl 70, stoolOff 70, pushUp 69, '
          'cheerBunnyHop 68, shortDropBounce 68, stackKnockedOver 68, '
          'petAnimal 67, cheerFlip 65, dramaScream 64, kickJump 64',
      'yellow clothOffFloor':
          'crawl 135, landHard 95, fallKneesHands 90, fallSlipGetUp 80, '
          'emoGrief 76, fallBuckle 67, fallFaceFirst 67, seizaBow 66, '
          'fallCollapse 62, kneel 60',
      'yellow legThroughCloth':
          'stoolIdle 46, kickSpinHigh 45, wallClimb 37, repairCrouch 34, '
          'kneel 33, land 32, jumpBigForward 29, kneelChildTalk 21, '
          'dramaHairToss 18, kneelToChild 12, kneelChildUp 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 176, dramaSplits 105, bedGetIn 92, bedGetUp 92, '
          'partyCrawl 92, poseSitBack 87, shortSpinDrop 87, boxPickUp 84, '
          'boxPutDown 84, poseSitBackMirror 84, wallKickRight 84, '
          'groundPoundStart 81, kickKungFu 81, runCrash 81, '
          'fallThrownBack 80, shortKickSpin 80, pushUp 79, hatchOut 78, '
          'kickFront 78, wallKickLeft 78, fallCurlUp 77, hatchIn 77, '
          'getUp 75, jumpBigForward 75, swimOut 74, fallSlipFeetUp 72, '
          'groundPoundLand 72, kickSnap 72, lie 70, offBalance 69, sit 68, '
          'seizaBow 66, fallWornOut 65, doubleJump 63, minePlace 63, '
          'standUp 63, dogeza 60, stackGetUp 57, repairCrouch 56, '
          'longJump 54, shortDropBounce 54',
      'yellow clothOffFloor':
          'crawl 171, fallKneesHands 108, dogeza 100, landHard 96, '
          'fallBuckle 76, seizaBow 68, fallCollapse 64, fallFaceFirst 61',
      'yellow legThroughCloth':
          'wallClimb 52, benchSit 50, benchUp 50, kickSpinBack 45, '
          'kneelChildUp 43, kneelChildTalk 42, ladderClimb 42, secondHop 40, '
          'kneel 38, fallSlipGetUp 37, boxDuck 36, kickHighRound 36, '
          'kickLowFlurry 36, kneelToChild 35, stoolOff 35, stoolSit 33, '
          'emoSulk 32, crawl 31, kickSpinHigh 30, stoolIdle 30, '
          'stoolDrink 29, kickSideDouble 27, ladderClimbTop 27, landHard 27, '
          'crouchWalk 24, fall 24, stackKnockedOver 24, kickJump 23, '
          'limitWildWings 23, revive 22, limitOverdrive 20, sadKneel 20, '
          'sofaFlop 20, groundPoundFall 19, fallKneesHands 18, '
          'fallBuckle 16, benchListen 14, fallTripReach 12, jumpBig 12, '
          'bow 11, rideOllie_b47 11',
    },
  },
  'low_skirt_tartan_zip': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 169, dogeza 93, ladderClimb 93, stoolIdle 93, '
          'fallBuckle 92, hatchIn 92, offBalance 92, stoolDrink 92, '
          'stoolSit 92, fall 91, hatchOut 91, secondHop 90, shrineBow 90, '
          'groundPoundLand 89, wallKickLeft 89, kickKungFu 87, benchSit 86, '
          'benchUp 86, crawl 86, fallSlipGetUp 86, ledgeClimbUp 86, '
          'benchListen 85, landHard 85, seizaBow 85, emoSulk 84, '
          'shortSpinDrop 84, sit 84, sofaFlop 84, stackGetUp 84, '
          'bedGetIn 83, bedGetUp 83, tableListen 83, fallCurlUp 82, '
          'fallWornOut 82, getUp 82, groundPoundStart 82, kickFront 82, '
          'kickLowFlurry 82, standUp 82, ladderClimbTop 81, minePlace 81, '
          'benchLaugh 79, fallKneesHands 79, revive 79, runCrash 79, '
          'fallThrownBack 78, groundPoundFall 77, kickSnap 77, longJump 77, '
          'wallKickRight 77, emoGrief 76, stoolOff 76, doubleJump 73, '
          'wallClimb 73, boxDuck 70, jumpBigForward 70, jumpBig 69, '
          'dramaScream 67, lie 67, stackKnockedOver 67, fallTripReach 65, '
          'kickSpinBack 65, fallSlipFeetUp 63, cheerBunnyHop 62, '
          'tableTalk 61, shortDropBounce 58, petAnimal 54, cheerFlip 53',
      'yellow clothOffFloor':
          'crawl 121, landHard 110, fallSlipGetUp 90, seizaBow 88, '
          'emoGrief 74, fallKneesHands 73, fallCollapse 67, dogeza 66, '
          'fallFaceFirst 66, kneel 61',
      'yellow legThroughCloth':
          'benchTalk 46, land 46, standFromChair 43, sitChair 41, '
          'repairCrouch 36, kneel 33, openChest 29, kneelChildTalk 18, '
          'pickUp 18, pushUp 18, boxPutDown 17, boxPickUp 16, '
          'dramaHairToss 16, dramaSplits 16, kneelChildUp 13, '
          'kneelToChild 13, riverKnees 12, fallDiveOver 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 150, dramaSplits 94, benchListen 92, bedGetUp 87, '
          'partyCrawl 87, runCrash 86, stackGetUp 86, bedGetIn 85, '
          'benchSit 83, benchUp 83, fallThrownBack 83, pushUp 83, '
          'kickKungFu 82, lie 82, minePlace 82, kickFront 81, '
          'kickLowFlurry 81, poseSitBack 76, jumpBigForward 75, longJump 75, '
          'groundPoundStart 74, kickSnap 74, boxPickUp 73, boxPutDown 73, '
          'fallWornOut 73, poseSitBackMirror 73, standUp 73, seizaBow 71, '
          'fallCurlUp 70, hatchIn 70, hatchOut 70, getUp 68, offBalance 68, '
          'shortSpinDrop 67, fallSlipFeetUp 65, groundPoundLand 65, '
          'ladderClimb 65, sit 60, repairCrouch 59, crawl 58, fall 56, '
          'dogeza 53, doubleJump 53, secondHop 53',
      'yellow clothOffFloor':
          'crawl 151, dogeza 107, fallKneesHands 103, landHard 89, '
          'seizaBow 88, fallBuckle 69, fallCollapse 68, emoGrief 59',
      'yellow legThroughCloth':
          'stoolDrink 52, wallKickLeft 50, kneelChildUp 47, kneelToChild 47, '
          'wallKickRight 46, kneelChildTalk 45, shortDropBounce 45, '
          'kickSideDouble 42, kickJump 41, kneel 39, wallClimb 38, '
          'kickSpinBack 35, fallSlipGetUp 33, emoSulk 31, fallBuckle 31, '
          'revive 31, landHard 29, sadKneel 28, ladderClimbTop 26, '
          'stoolIdle 26, stoolOff 26, crouchWalk 25, fallKneesHands 25, '
          'kickSpinHigh 25, shrineBow 25, boxDuck 23, sofaFlop 23, '
          'dramaScream 22, stoolSit 22, groundPoundFall 20, ledgeClimbUp 18, '
          'limitOverdrive 17, dramaHairToss 16, emoGrief 16, jumpBig 15, '
          'rideOllie_b47 15, rideOllie_b51 15, rideOllie_s60 15, '
          'rideOllie_s80 15, rideOllie_b42 14, kickHighRound 13, '
          'fallTripReach 11, stackKnockedOver 11',
    },
  },
  'low_skirt_tiers_piped': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 256, shortSpinDrop 245, kickHandstand 220, '
          'kickSpinHigh 207, fallDiveOver 173, kickFront 162, shyTwist 139, '
          'chainRiver 123, kickSpinBack 122, happyFeet 118, '
          'ladderClimbTop 95, poseSitBackMirror 92, fallSlipFeetUp 90, '
          'doubleJump 89, lie 89, wallClimb 89, partyCrawl 85, '
          'fallThrownBack 84, ladderClimb 84, groundPoundLand 83, '
          'boxPutDown 82, fallSlipGetUp 82, fallWornOut 82, offBalance 82, '
          'runCrash 82, dogeza 81, dramaSplits 81, groundPoundStart 81, '
          'pushUp 81, fallCurlUp 80, longJump 80, poseSitBack 80, '
          'hatchIn 79, hatchOut 79, bedGetUp 78, kickKungFu 78, crawl 77, '
          'minePlace 77, jumpBigForward 74, kickSnap 73, wallKickLeft 73, '
          'sit 72, bedGetIn 71, boxPickUp 71, shortDropBounce 71, '
          'repairCrouch 69, seizaBow 66, benchSit 65, benchUp 65, '
          'standUp 64, landHard 63, getUp 61, emoSulk 58, wallKickRight 58, '
          'stoolIdle 57, stoolOff 57, stackGetUp 56, stoolDrink 56, '
          'stoolSit 55, secondHop 52',
      'yellow clothOffFloor':
          'crawl 171, fallKneesHands 137, landHard 123, dogeza 117, '
          'emoGrief 106, seizaBow 103, fallBuckle 102, fallFaceFirst 81, '
          'kneel 81, fallCollapse 80, fallSlipGetUp 79, emoLoneliness 75, '
          'sadKneel 65',
      'yellow legThroughCloth':
          'fallKneesHands 50, fallTripReach 43, benchListen 42, kickJump 36, '
          'stackKnockedOver 36, fall 34, kneel 33, boxDuck 31, dead 30, '
          'emoGrief 30, fallBellySlide 29, fallDespair 29, '
          'kneelChildTalk 28, tableListen 28, kneelChildUp 27, '
          'kneelToChild 27, revive 27, fallCollapse 26, fallBuckle 25, '
          'fieldKnees 23, jumpBig 22, dramaScream 21, fallFaceFirst 21, '
          'ledgeClimbUp 21, benchLaugh 20, ko 20, emoLoneliness 19, '
          'dramaHairToss 17, sadKneel 17, sofaFlop 16, swimOut 12',
    },
    'male': {
      'red legThroughCloth':
          'shortKickSpin 266, shortSpinDrop 256, kickHandstand 175, '
          'dramaCartwheel 119, fallSlipFeetUp 95, groundPoundStart 95, '
          'partyCrawl 95, pushUp 95, benchSit 94, benchUp 94, hatchIn 94, '
          'hatchOut 94, stackKnockedOver 94, doubleJump 93, stoolOff 93, '
          'stoolSit 93, bedGetIn 92, fallThrownBack 92, poseSitBack 92, '
          'bedGetUp 91, crawl 90, poseSitBackMirror 90, offBalance 89, '
          'secondHop 88, stoolDrink 88, runCrash 87, kickSpinHigh 86, '
          'boxPickUp 85, boxPutDown 85, getUp 85, stackGetUp 85, '
          'stoolIdle 84, fallCurlUp 83, kickHighRound 83, dramaSplits 82, '
          'fall 81, groundPoundLand 81, lie 81, sit 81, seizaBow 78, '
          'standUp 77, fallWornOut 76, dogeza 74, kickKungFu 74, '
          'shortDropBounce 74, kickFront 72, wallKickLeft 72, '
          'wallKickRight 72, ladderClimb 69, fallKneesHands 68, '
          'minePlace 67, kickJump 66, kickSnap 66, wallClimb 65, '
          'fallSlipGetUp 63, boxDuck 58, groundPoundFall 58, jumpBig 58, '
          'ladderClimbTop 58, longJump 58, revive 56, fallTripReach 54, '
          'shrineBow 53',
      'yellow clothOffFloor':
          'crawl 200, landHard 174, fallKneesHands 143, dogeza 126, '
          'fallBuckle 107, emoGrief 98, seizaBow 97, fallFaceFirst 86, '
          'fallCollapse 80, emoLoneliness 58',
      'yellow legThroughCloth':
          'emoSulk 52, repairCrouch 50, kickSpinBack 48, landHard 42, '
          'kneel 37, ledgeClimbUp 33, fallBellySlide 31, fallCollapse 29, '
          'fallFaceFirst 26, dead 25, dramaHairToss 20, sadKneel 19, '
          'fallDespair 17, kneelChildUp 17, benchListen 13, '
          'kneelChildTalk 12, kneelToChild 12, swimOut 12, ko 11',
    },
  },
  'low_skirt_washed_scallop': {
    'female': {
      'red legThroughCloth':
          'shortSpinDrop 244, kickHandstand 153, kickSpinHigh 95, '
          'jumpBigForward 93, secondHop 93, fallCurlUp 92, minePlace 92, '
          'fallKneesHands 91, kickJump 91, fall 90, doubleJump 89, '
          'fallSlipGetUp 88, kickKungFu 88, ladderClimb 88, landHard 87, '
          'stoolIdle 87, crawl 86, hatchIn 86, poseSitBackMirror 86, '
          'pushUp 86, shrineBow 86, benchSit 85, offBalance 85, seizaBow 85, '
          'dogeza 84, kickFront 84, stoolDrink 84, standUp 83, bedGetUp 82, '
          'groundPoundLand 82, groundPoundStart 82, longJump 82, sit 82, '
          'wallKickLeft 82, bedGetIn 81, fallThrownBack 81, kickSpinBack 81, '
          'lie 81, repairCrouch 81, benchUp 79, getUp 79, fallSlipFeetUp 78, '
          'hatchOut 78, kickSnap 78, partyCrawl 78, fallWornOut 76, '
          'wallKickRight 76, fallBuckle 74, stoolOff 74, shortKickSpin 73, '
          'runCrash 72, benchListen 70, sofaFlop 69, stoolSit 69, '
          'fallTripReach 68, revive 67, stackGetUp 67, ladderClimbTop 66, '
          'tableListen 66, stackKnockedOver 64, jumpBig 58, boxDuck 55, '
          'groundPoundFall 55, emoSulk 51, wallClimb 51',
      'yellow clothOffFloor':
          'landHard 123, crawl 114, seizaBow 111, emoGrief 105, dogeza 86, '
          'kneel 80, fallSlipGetUp 78, fallFaceFirst 77, fallCollapse 74, '
          'emoLoneliness 73, fallKneesHands 71',
      'yellow legThroughCloth':
          'benchLaugh 49, shortDropBounce 48, poseSitBack 47, emoGrief 45, '
          'kneelToChild 43, kneelChildTalk 42, kneelChildUp 42, '
          'cheerFlip 39, dramaSplits 38, dramaScream 37, cheerBunnyHop 35, '
          'land 34, kneel 33, emoLoneliness 28, kickHighRound 28, '
          'dramaHairToss 27, boxPickUp 26, boxPutDown 25, swimOut 18',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 179, fallCurlUp 95, offBalance 95, '
          'fallSlipFeetUp 94, ladderClimbTop 93, benchSit 92, benchUp 92, '
          'stoolSit 89, boxDuck 88, groundPoundStart 88, dramaSplits 87, '
          'stoolIdle 87, stoolOff 87, doubleJump 86, fall 86, '
          'poseSitBackMirror 86, kickJump 85, shortSpinDrop 85, '
          'wallKickRight 85, secondHop 84, sit 84, stoolDrink 83, '
          'kickKungFu 82, wallKickLeft 82, crawl 81, groundPoundLand 81, '
          'ladderClimb 81, landHard 81, stackKnockedOver 81, '
          'fallThrownBack 80, getUp 80, kickFront 80, runCrash 80, '
          'seizaBow 79, jumpBig 78, shortKickSpin 78, revive 77, dogeza 75, '
          'swimOut 74, kickSnap 73, pushUp 73, hatchOut 72, '
          'fallSlipGetUp 70, hatchIn 69, wallClimb 69, fallWornOut 68, '
          'sofaFlop 68, bedGetUp 67, minePlace 66, standUp 66, '
          'fallBuckle 63, longJump 63, poseSitBack 62, bedGetIn 60, '
          'boxPickUp 60, boxPutDown 60, groundPoundFall 59, '
          'fallKneesHands 58, kickSpinBack 58, repairCrouch 57, '
          'stackGetUp 57, emoSulk 53, kickSpinHigh 53',
      'yellow clothOffFloor':
          'landHard 178, crawl 166, emoGrief 96, seizaBow 81, '
          'fallCollapse 75, fallKneesHands 73, fallFaceFirst 70, dogeza 63, '
          'emoLoneliness 62',
      'yellow legThroughCloth':
          'partyCrawl 50, kickHighRound 43, kneel 34, lie 34, '
          'jumpBigForward 32, shortDropBounce 27, sadKneel 20, '
          'dramaHairToss 18, kneelChildTalk 18, kneelChildUp 17, '
          'kneelToChild 17, land 11',
    },
  },
  'low_skirt_wrap': {
    'female': {
      'red legThroughCloth':
          'kickHandstand 175, benchSit 93, benchUp 93, dramaSplits 93, '
          'groundPoundFall 93, groundPoundLand 93, sit 93, crawl 92, '
          'fallBuckle 92, longJump 92, offBalance 92, secondHop 92, fall 91, '
          'minePlace 91, shrineBow 91, benchListen 90, boxPutDown 90, '
          'doubleJump 90, fallThrownBack 90, groundPoundStart 90, '
          'poseSitBackMirror 90, shortSpinDrop 90, tableListen 90, '
          'benchLaugh 89, revive 89, seizaBow 89, stackGetUp 89, standUp 89, '
          'dogeza 88, fallCurlUp 88, fallWornOut 88, kickKungFu 88, '
          'runCrash 88, fallKneesHands 87, ladderClimbTop 87, stoolDrink 87, '
          'stoolOff 86, cheerFlip 85, hatchIn 85, ladderClimb 85, '
          'fallSlipGetUp 84, landHard 84, hatchOut 83, lie 83, '
          'wallKickRight 83, emoGrief 82, poseSitBack 82, stoolSit 82, '
          'wallKickLeft 82, boxDuck 81, getUp 81, jumpBig 81, kickFront 81, '
          'stoolIdle 81, bedGetIn 80, boxPickUp 80, partyCrawl 79, '
          'bedGetUp 78, fallSlipFeetUp 78, swimOut 78, emoSulk 77, '
          'kickSnap 77, dramaScream 76, kickSpinBack 76, tableTalk 76, '
          'sofaFlop 75, stackKnockedOver 75, cheerBunnyHop 74, '
          'shortKickSpin 74, shortDropBounce 69, jumpBigForward 62',
      'yellow clothOffFloor':
          'crawl 129, landHard 102, fallSlipGetUp 88, fallKneesHands 84, '
          'emoGrief 79, fallFaceFirst 71, seizaBow 69, kneel 68, '
          'fallCollapse 65, emoLoneliness 61, dogeza 60, fallBuckle 57',
      'yellow legThroughCloth':
          'petAnimal 48, wallClimb 47, land 38, repairCrouch 35, '
          'kickSpinHigh 34, kneel 32, kneelChildTalk 20, openChest 20, '
          'pushUp 20, dramaHairToss 15, riverKnees 15, fallTripReach 12, '
          'kneelToChild 12, kneelChildUp 11',
    },
    'male': {
      'red legThroughCloth':
          'kickHandstand 154, wallKickRight 89, bedGetIn 88, partyCrawl 85, '
          'shortSpinDrop 85, wallKickLeft 85, bedGetUp 84, runCrash 84, '
          'stackGetUp 84, dramaSplits 83, fallThrownBack 83, lie 83, '
          'kickKungFu 81, pushUp 81, minePlace 80, poseSitBackMirror 80, '
          'kickFront 78, shortKickSpin 78, poseSitBack 77, dogeza 76, '
          'boxPickUp 75, boxPutDown 75, groundPoundStart 74, kickSnap 72, '
          'fallCurlUp 71, hatchIn 69, hatchOut 69, getUp 68, '
          'groundPoundLand 66, fallSlipFeetUp 65, offBalance 65, '
          'wallClimb 65, sit 61, seizaBow 60, doubleJump 59, fallWornOut 58, '
          'kickSpinBack 58, standUp 58, repairCrouch 57, fall 53',
      'yellow clothOffFloor':
          'crawl 175, fallKneesHands 107, dogeza 98, landHard 94, '
          'fallBuckle 74, fallCollapse 67',
      'yellow legThroughCloth':
          'longJump 48, jumpBigForward 47, benchSit 46, benchUp 46, '
          'kneelChildTalk 46, fallSlipGetUp 42, ladderClimb 42, '
          'secondHop 41, kneelChildUp 40, kneelToChild 40, crawl 36, '
          'kickLowFlurry 36, emoSulk 34, kneel 34, landHard 33, stoolOff 33, '
          'kickSpinHigh 31, kickSideDouble 29, stoolIdle 28, boxDuck 27, '
          'stoolDrink 26, stoolSit 26, benchListen 25, crouchWalk 25, '
          'shortDropBounce 24, ladderClimbTop 23, limitWildWings 22, '
          'stackKnockedOver 22, kickJump 20, groundPoundFall 19, '
          'limitOverdrive 19, jumpBig 18, revive 17, sadKneel 17, '
          'sofaFlop 17, kickHighRound 15, shrineBow 15, emoGrief 13, '
          'dramaHairToss 12, fallBuckle 12, ledgeClimbUp 11, '
          'rideOllie_b47 11, rideOllie_b51 11, rideOllie_s60 11, '
          'rideOllie_s80 11',
    },
  },
  'low_sleep_fish': {
    'female': {
      'yellow armInTrunk': 'swimOut 32, ledgeQuickUp 28',
      'yellow hemInLeg': 'wallClimb 33',
    },
    'male': {
      'yellow armInTrunk':
          'ledgeQuickUp 45, swimOut 45, ledgeJumpUp 36, robot 29, lie 28',
      'yellow hemInLeg':
          'wallClimb 45, kickHighRound 33, kickSideDouble 31, partyCrawl 30, '
          'repairCrouch 29, hatchIn 28, limitOverdrive 28',
    },
  },
  'low_sleep_letters': {
    'female': {
      'yellow hemInLeg': 'wallClimb 37, emoSulk 30, kickSideDouble 29',
    },
    'male': {
      'yellow armInLeg': 'saikeireiFolded 28',
      'yellow armInTrunk': 'ledgeQuickUp 30, swimOut 30',
      'yellow hemInLeg':
          'wallClimb 48, kickHighRound 41, shortDropBounce 41, '
          'kneelChildTalk 36, kickSideDouble 34, repairCrouch 33, '
          'limitOverdrive 28',
    },
  },
  'low_sleep_lettuce': {
    'female': {
      'yellow armInTrunk': 'swimOut 28',
      'yellow hemInLeg': 'wallClimb 34',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 42, ledgeQuickUp 40, ledgeJumpUp 32',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 33, limitOverdrive 28, '
          'ledgeClimbUp 27, hatchIn 26, partyCrawl 26',
    },
  },
  'low_sock_fading': {'female': {}, 'male': {}},
  'low_sock_folk': {'female': {}, 'male': {}},
  'low_sock_net_wide': {'female': {}, 'male': {}},
  'low_sock_party': {'female': {}, 'male': {}},
  'low_sock_party_dots': {'female': {}, 'male': {}},
  'low_sock_side_stripe': {'female': {}, 'male': {}},
  'low_sock_slashed': {'female': {}, 'male': {}},
  'low_sock_thigh_garden': {'female': {}, 'male': {}},
  'low_sock_tights': {'female': {}, 'male': {}},
  'low_sock_uprights': {'female': {}, 'male': {}},
  'low_sweat_off_number': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 29',
      'yellow armInTrunk': 'swimOut 35, ledgeQuickUp 30',
      'yellow handInHand': 'limitSteelRush 27, energyHold 26',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 29',
      'yellow armInTrunk':
          'ledgeQuickUp 46, swimOut 46, ledgeJumpUp 31, robot 31, lie 29',
      'yellow handInHand': 'ropeClimb 28, energyHold 27, energyFire 26',
    },
  },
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
  'low_sweat_tiger': {
    'female': {'yellow armInTrunk': 'swimOut 36, ledgeQuickUp 31'},
    'male': {
      'yellow armInHead': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 49, ledgeQuickUp 48, ledgeJumpUp 39, ledgeJumpUpRun 35, '
          'robot 33, lie 31',
      'yellow hemInLeg':
          'wallClimb 35, kickHighRound 31, ledgeClimbUp 31, '
          'limitOverdrive 28, partyCrawl 28',
    },
  },
  'low_swim_bars': {'female': {}, 'male': {}},
  'low_swim_board': {
    'female': {
      'yellow armInLeg': 'boxPutDown 30, boxPickUp 29',
      'yellow legInLeg': 'dodgeStep 26',
    },
    'male': {},
  },
  'low_swim_bottoms_high': {'female': {}, 'male': {}},
  'low_swim_bottoms_low': {'female': {}, 'male': {}},
  'low_swim_bottoms_sport': {'female': {}, 'male': {}},
  'low_swim_corner': {'female': {}, 'male': {}},
  'low_swim_one_bands': {'female': {}, 'male': {}},
  'low_swim_one_belted': {'female': {}, 'male': {}},
  'low_swim_one_net': {'female': {}, 'male': {}},
  'low_swim_one_piped': {'female': {}, 'male': {}},
  'low_swim_one_strapless': {'female': {}, 'male': {}},
  'low_swim_one_sunburst': {'female': {}, 'male': {}},
  'low_swim_one_tropic': {'female': {}, 'male': {}},
  'low_swim_one_zigzag': {'female': {}, 'male': {}},
  'low_swim_paper': {'female': {}, 'male': {}},
  'low_swim_sides': {'female': {}, 'male': {}},
  'low_swim_swoop': {'female': {}, 'male': {}},
  'low_swim_top_band': {'female': {}, 'male': {}},
  'low_swim_top_halter': {'female': {}, 'male': {}},
  'low_swim_top_scallop': {'female': {}, 'male': {}},
  'low_swim_top_sport': {'female': {}, 'male': {}},
  'low_swim_tropic': {'female': {}, 'male': {}},
  'low_swim_zigzag': {'female': {}, 'male': {}},
  'low_tank_flower_mesh': {
    'female': {
      'yellow handInHand':
          'emoContempt 29, emoHollowDread 29, emoUnimpressed 29, '
          'leanWall 29, poseArmsFolded 29, poseArmsFoldedMirror 29',
    },
    'male': {
      'yellow handInHand':
          'emoContempt 32, emoUnimpressed 32, poseArmsFolded 32, '
          'emoHollowDread 28, leanWall 26',
    },
  },
  'low_tank_slashed': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_tee_bonfire': {
    'female': {
      'yellow handInHand':
          'emoContempt 28, emoUnimpressed 28, leanWall 28, poseArmsFolded 28',
    },
    'male': {
      'yellow armInLeg': 'saikeireiFolded 28',
      'yellow handInHand': 'poseArmsFoldedMirror 31',
      'yellow hemInLeg': 'wallClimb 29, kickHighRound 27',
    },
  },
  'low_tee_drips': {
    'female': {
      'yellow armInLeg': 'keireiFolded 29',
      'yellow handInHand':
          'emoStrainPucker 37, saikeireiFolded 35, emoContentment 33',
    },
    'male': {
      'yellow hemInLeg': 'wallClimb 36, kickHighRound 34, ledgeClimbUp 31',
    },
  },
  'low_tee_gym_piped': {
    'female': {
      'yellow handInHand': 'poseArmsFoldedMirror 29, emoHollowDread 27',
    },
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_tee_harness_rings': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_tee_harness_stripes': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_tee_jumper_tied': {
    'female': {},
    'male': {
      'yellow handInHand': 'poseArmsFoldedMirror 29, standCrossedRock 27',
      'yellow hemInLeg': 'limitOverdrive 28, ledgeClimbUp 27',
    },
  },
  'low_tee_ringer_crop': {'female': {}, 'male': {}},
  'low_tee_shoulder_layer': {
    'female': {
      'yellow armInLeg': 'boxPickUp 33, boxPutDown 33',
      'yellow handInHand':
          'emoContentment 33, emoShyness 33, emoStrainPucker 32, '
          'emoContempt 26, emoUnimpressed 26, poseArmsFolded 26',
      'yellow hemInLeg': 'wallClimb 26',
    },
    'male': {
      'yellow armInLeg': 'swimOut 31, boxPutDown 29, boxPickUp 28',
      'yellow armInTrunk': 'ledgeQuickUp 30, swimOut 30',
      'yellow handInHand':
          'poseArmsFolded 33, poseHemKick 31, emoContempt 28, '
          'emoUnimpressed 28',
      'yellow hemInLeg':
          'kickHighRound 28, limitOverdrive 28, wallClimb 27, partyCrawl 26',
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
  'low_tee_striped_short': {
    'female': {},
    'male': {
      'yellow handInHand': 'emoContentment 26, eshakuFolded 26',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_tee_thorns': {
    'female': {},
    'male': {'yellow hemInLeg': 'wallClimb 30, kickHighRound 28'},
  },
  'low_tee_torn_net': {
    'female': {
      'yellow handInHand': 'emoHollowDread 27, poseArmsFoldedMirror 27',
    },
    'male': {
      'yellow handInHand':
          'standCrossedRock 35, eshakuFolded 34, keireiFolded 32, '
          'emoContentment 29, poseHemKick 26',
      'yellow hemInLeg': 'limitOverdrive 28, kickHighRound 27, ledgeClimbUp 26',
    },
  },
  'low_tee_washed_imp': {
    'female': {
      'yellow armInLeg': 'boxPickUp 34, boxPutDown 34, swimOut 27',
      'yellow armInTrunk': 'swimOut 26',
      'yellow hemInLeg': 'wallClimb 38, emoSulk 31',
    },
    'male': {
      'yellow armInLeg':
          'boxPutDown 33, swimOut 33, boxPickUp 32, saikeireiFolded 27',
      'yellow armInTrunk': 'swimOut 41, ledgeQuickUp 40, ledgeJumpUp 32',
      'yellow hemInLeg':
          'kickHighRound 42, shortDropBounce 41, wallClimb 41, '
          'kickSideDouble 34, repairCrouch 34, partyCrawl 30, '
          'limitOverdrive 28',
    },
  },
  'low_top_batwing': {
    'female': {
      'red armInTrunk': 'swimOut 67',
      'red sleeveInHead': 'dead 62',
      'yellow armInHead':
          'poseArmOnHead 53, poseArmOnHeadMirror 53, ledgeDrop 42',
      'yellow armInLeg': 'swimOut 35',
      'yellow armInTrunk':
          'ledgeJumpUp 59, ledgeQuickUp 59, robot 58, lie 53, '
          'ledgeJumpUpRun 52, ropeClimb 46, ledgeQuickUpRun 40, dead 38',
      'yellow handInHand':
          'energyRecoil 50, energyHold 49, mixReach 48, energyFire 47, '
          'ropeClimb 44, standCrossedRock 31',
    },
    'male': {
      'red armInTrunk':
          'swimOut 82, ledgeQuickUp 73, ledgeJumpUp 71, lie 67, robot 67',
      'yellow armInHead':
          'poseArmOnHead 52, poseArmOnHeadMirror 52, ledgeDrop 40',
      'yellow armInLeg': 'swimOut 40',
      'yellow armInTrunk':
          'ledgeJumpUpRun 58, ledgeQuickUpRun 56, dead 50, ropeClimb 38, '
          'pushUp 31, wallClimb 28',
      'yellow handInHand':
          'energyHold 53, energyFire 51, energyRecoil 50, ropeClimb 48, '
          'mixReach 40, stance 36, shiverCold 29',
      'yellow hemInLeg':
          'partyCrawl 35, kickHighRound 32, ledgeClimbUp 28, '
          'limitOverdrive 28, poseSitBack 28',
    },
  },
  'low_top_bows_laced': {'female': {}, 'male': {}},
  'low_top_brocade': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_top_cone_studs': {'female': {}, 'male': {}},
  'low_top_cone_studs_net': {
    'female': {},
    'male': {'yellow handInHand': 'standCrossedRock 29, standArmsCrossed 28'},
  },
  'low_top_contrast_laces': {
    'female': {},
    'male': {'yellow hemInLeg': 'limitOverdrive 28'},
  },
  'low_top_crochet_squares': {
    'female': {
      'yellow handInHand':
          'poseArmsFoldedMirror 33, emoHollowDread 28, emoContempt 26, '
          'emoUnimpressed 26, leanWall 26, poseArmsFolded 26',
    },
    'male': {
      'yellow handInHand': 'standCrossedRock 28',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_top_eyes_shoulder': {'female': {}, 'male': {}},
  'low_top_flight': {
    'female': {},
    'male': {
      'yellow armInTrunk': 'swimOut 34, ledgeQuickUp 33',
      'yellow handInHand': 'standCrossedRock 36',
    },
  },
  'low_top_fur_points': {'female': {}, 'male': {}},
  'low_top_net_buckles': {
    'female': {},
    'male': {'yellow handInHand': 'standCrossedRock 32, standArmsCrossed 29'},
  },
  'low_top_off_shoulder_corset': {
    'female': {},
    'male': {
      'yellow handInHand':
          'standCrossedRock 32, eshakuFolded 31, standArmsCrossed 30, '
          'keireiFolded 29',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_top_rivets': {'female': {}, 'male': {}},
  'low_top_scrubber': {
    'female': {},
    'male': {'yellow handInHand': 'standArmsCrossed 26, standCrossedRock 26'},
  },
  'low_top_sequins': {'female': {}, 'male': {}},
  'low_top_shrug_lime': {
    'female': {},
    'male': {'yellow handInHand': 'standCrossedRock 37, standArmsCrossed 35'},
  },
  'low_top_smocked': {'female': {}, 'male': {}},
  'low_top_spikes_chains': {'female': {}, 'male': {}},
  'low_track_camo': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk': 'swimOut 36, ledgeQuickUp 32',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 50, ledgeQuickUp 49, ledgeJumpUp 41, robot 34, lie 33, '
          'ledgeJumpUpRun 31',
      'yellow hemInLeg':
          'wallClimb 34, kickHighRound 33, hatchIn 28, limitOverdrive 28, '
          'fallThrownBack 27, partyCrawl 27',
    },
  },
  'low_trousers_camo': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
    },
  },
  'low_trousers_chef': {
    'female': {},
    'male': {
      'yellow armInLeg': 'swimOut 29',
      'yellow hemInLeg': 'shortDropBounce 26',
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
  'low_trousers_laced_sides': {'female': {}, 'male': {}},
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
  'low_trousers_pegs_checked': {
    'female': {},
    'male': {'yellow hemInLeg': 'shortDropBounce 26'},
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
  'low_trousers_quilt': {
    'female': {
      'yellow armInLeg': 'swimOut 41, boxPickUp 31, boxPutDown 31, pushUp 30',
      'yellow hemInLeg': 'sleep 29',
      'yellow legInLeg':
          'poseWallLean 37, poseWallLeanMirror 37, riverKnees 32, '
          'dodgeStep 31, poseHipsCross 29, poseHipsCrossMirror 29, '
          'maskFeetB 26',
    },
    'male': {
      'yellow armInLeg': 'swimOut 57, boxPutDown 29, boxPickUp 28',
      'yellow hemInLeg': 'kneelChildTalk 29',
      'yellow legInLeg':
          'poseWallLean 36, poseWallLeanMirror 36, sleep 35, riverKnees 34, '
          'clubWave 30, dodgeStep 30, singReach 30, breakRock 28, '
          'maskFeetB 26',
    },
  },
  'low_trousers_scraps': {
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
  'low_trousers_scrawl': {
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
  'low_trousers_scrubs': {
    'female': {},
    'male': {'yellow hemInLeg': 'shortDropBounce 26'},
  },
  'low_trousers_shapes': {
    'female': {},
    'male': {'yellow hemInLeg': 'kneelChildTalk 26, shortDropBounce 26'},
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
  'low_trousers_uniform': {
    'female': {},
    'male': {'yellow hemInLeg': 'shortDropBounce 26'},
  },
  'low_trousers_wrap': {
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
  'low_uniform_dress': {
    'female': {
      'yellow handInHand':
          'emoContempt 33, emoHollowDread 33, emoUnimpressed 33, '
          'leanWall 33, poseArmsFolded 33, poseArmsFoldedMirror 33, '
          'poseHemKickMirror 33',
    },
    'male': {
      'yellow handInHand':
          'standCrossedRock 39, emoContentment 31, eshakuFolded 30, '
          'keireiFolded 29, standArmsCrossed 26',
      'yellow hemInLeg': 'kickHighRound 28, ledgeClimbUp 28, limitOverdrive 28',
    },
  },
  'low_uniform_field': {
    'female': {
      'yellow armInTrunk': 'swimOut 38, ledgeQuickUp 33',
      'yellow hemInLeg': 'wallClimb 36, emoSulk 30',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 26, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 51, ledgeQuickUp 50, ledgeJumpUp 41, robot 35, lie 33',
      'yellow hemInLeg':
          'wallClimb 47, shortDropBounce 42, kickHighRound 41, '
          'repairCrouch 34, kickSideDouble 33, limitOverdrive 28',
    },
  },
  'low_uniform_knotted': {
    'female': {},
    'male': {'yellow handInHand': 'poseHemKick 32, standCrossedRock 27'},
  },
  'low_uniform_officer': {
    'female': {
      'yellow handInHand':
          'leanWall 39, emoContempt 34, emoUnimpressed 34, '
          'poseArmsFolded 34, emoHollowDread 28, emoStrainPucker 28, '
          'poseHandsFront 27',
    },
    'male': {
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg':
          'wallClimb 32, limitOverdrive 28, kickHighRound 27, ledgeClimbUp 27',
    },
  },
  'low_uniform_parade': {
    'female': {},
    'male': {
      'yellow handInHand':
          'standCrossedRock 40, standArmsCrossed 27, poseHandsFront 26',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_uniform_shirt_long': {
    'female': {
      'yellow handInHand':
          'emoContempt 37, emoHollowDread 37, emoUnimpressed 37, '
          'leanWall 37, poseArmsFolded 37, poseArmsFoldedMirror 35, '
          'poseHemKickMirror 31',
    },
    'male': {'yellow handInHand': 'standCrossedRock 28'},
  },
  'low_uniform_shirt_short': {
    'female': {
      'yellow handInHand':
          'poseArmsFoldedMirror 32, emoHollowDread 28, emoContempt 26, '
          'emoUnimpressed 26, leanWall 26, poseArmsFolded 26',
    },
    'male': {'yellow handInHand': 'standCrossedRock 27'},
  },
  'low_vest_argyle_hearts': {
    'female': {'yellow handInHand': 'poseHemKickMirror 30'},
    'male': {
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg':
          'wallClimb 33, ledgeClimbUp 29, limitOverdrive 28, kickHighRound 26',
    },
  },
  'low_vest_chain_front': {'female': {}, 'male': {}},
  'low_vest_frayed_straps': {
    'female': {},
    'male': {'yellow handInHand': 'poseArmsFoldedMirror 32, emoHollowDread 31'},
  },
  'low_vest_patches': {
    'female': {'yellow handInHand': 'poseHemKickMirror 31, poseHandsFront 28'},
    'male': {
      'yellow handInHand':
          'emoContentment 33, emoContempt 28, emoUnimpressed 28, '
          'poseArmsFolded 28, poseHemKick 28',
      'yellow hemInLeg': 'kickHighRound 26',
    },
  },
  'low_vest_studded_crop': {
    'female': {
      'yellow handInHand': 'poseArmsFoldedMirror 27, emoHollowDread 26',
    },
    'male': {'yellow handInHand': 'standArmsCrossed 26'},
  },
  'low_vest_tailored': {
    'female': {},
    'male': {
      'yellow handInHand': 'standCrossedRock 26',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_vinyl_dress_top': {
    'female': {},
    'male': {'yellow handInHand': 'poseArmsFoldedMirror 33'},
  },
  'low_vinyl_skirt': {
    'female': {
      'red legThroughCloth':
          'shortKickSpin 270, shortSpinDrop 252, kickHandstand 238, '
          'kickSpinHigh 215, fallDiveOver 178, kickFront 176, lie 93, '
          'poseSitBackMirror 92, wallClimb 91, hatchOut 90, offBalance 90, '
          'getUp 89, kickKungFu 89, sit 89, fallThrownBack 88, hatchIn 88, '
          'seizaBow 88, fall 87, crawl 86, dogeza 86, doubleJump 86, '
          'kickSpinBack 86, secondHop 84, fallCurlUp 83, ladderClimb 81, '
          'standUp 81, fallSlipGetUp 79, fallSlipFeetUp 78, '
          'groundPoundStart 78, kickSnap 78, ladderClimbTop 78, '
          'dramaSplits 77, repairCrouch 77, fallKneesHands 76, landHard 76, '
          'pushUp 76, bedGetIn 74, fallWornOut 74, groundPoundLand 71, '
          'jumpBigForward 71, stoolOff 71, wallKickLeft 69, runCrash 68, '
          'stoolIdle 66, partyCrawl 65, longJump 64, wallKickRight 64, '
          'benchSit 63, minePlace 63, revive 63, stackKnockedOver 63, '
          'benchUp 62, boxDuck 62, poseSitBack 62, stoolDrink 62, '
          'bedGetUp 59, fallBuckle 57, jumpBig 56, stoolSit 54, boxPickUp 52',
      'yellow clothOffFloor':
          'landHard 204, seizaBow 130, emoGrief 126, crawl 108, '
          'fallSlipGetUp 100, dogeza 94, kneel 88, fallCollapse 85, '
          'emoLoneliness 81, fallFaceFirst 77, fallKneesHands 70, sadKneel 59',
      'yellow legThroughCloth':
          'groundPoundFall 49, kickHighRound 46, kneelChildTalk 43, '
          'kneelChildUp 42, kneelToChild 42, shrineBow 41, dramaHairToss 40, '
          'ledgeClimbUp 36, stackGetUp 36, kneel 34, boxPutDown 27, '
          'shortDropBounce 22, fallTripReach 21, kickJump 21, emoGrief 16, '
          'fallBellySlide 16, fallFaceFirst 15, runningMan 13, emoSulk 12, '
          'cheerFlip 11',
    },
    'male': {
      'red legThroughCloth':
          'shortKickSpin 281, shortSpinDrop 263, kickSpinHigh 220, '
          'kickFront 167, ladderClimbTop 103, poseSitBack 96, fallCurlUp 95, '
          'fallSlipFeetUp 95, fallSlipGetUp 95, runCrash 95, sit 95, '
          'hatchIn 94, ladderClimb 94, offBalance 94, hatchOut 92, '
          'kickHandstand 91, minePlace 91, poseSitBackMirror 91, '
          'seizaBow 91, groundPoundStart 89, crawl 87, longJump 87, '
          'secondHop 87, fall 86, bedGetIn 85, doubleJump 85, '
          'fallThrownBack 85, bedGetUp 84, dogeza 84, wallClimb 83, '
          'kickJump 82, stoolOff 81, stoolSit 81, standUp 80, '
          'wallKickRight 80, getUp 79, kickKungFu 79, partyCrawl 79, '
          'boxDuck 78, emoSulk 78, groundPoundLand 78, boxPickUp 77, '
          'stoolIdle 76, kickSpinBack 73, lie 73, stackKnockedOver 73, '
          'wallKickLeft 73, benchUp 72, landHard 72, benchSit 71, '
          'kickSnap 70, repairCrouch 70, fallWornOut 68, pushUp 68, '
          'stackGetUp 67, boxPutDown 63, stoolDrink 63, shortDropBounce 61, '
          'revive 57, fallBuckle 53',
      'yellow clothOffFloor':
          'landHard 191, crawl 162, emoGrief 114, fallKneesHands 108, '
          'seizaBow 93, dogeza 91, fallCollapse 86, fallBuckle 75, '
          'emoLoneliness 68, fallFaceFirst 68',
      'yellow legThroughCloth':
          'sofaFlop 52, dramaHairToss 51, jumpBig 51, fallKneesHands 49, '
          'groundPoundFall 49, cheerFlip 43, fallTripReach 43, emoGrief 42, '
          'kneel 41, jumpBigForward 38, sadKneel 34, kneelChildTalk 28, '
          'kneelChildUp 28, kneelToChild 28, kickHighRound 26, '
          'emoLoneliness 22, dramaSplits 21, land 20',
    },
  },
  'low_waist_braces': {'female': {}, 'male': {}},
  'low_waist_braces_striped': {'female': {}, 'male': {}},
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
  'low_work_apron': {
    'female': {
      'yellow handInHand':
          'poseArmsFoldedMirror 32, emoHollowDread 29, emoContempt 26, '
          'emoUnimpressed 26, leanWall 26, poseArmsFolded 26',
    },
    'male': {
      'yellow armInLeg': 'saikeireiFolded 30',
      'yellow handInHand': 'poseArmsFoldedMirror 37, emoContentment 30',
    },
  },
  'low_work_chef': {
    'female': {
      'yellow handInHand':
          'poseHandsFront 33, poseHemKickMirror 33, emoShyness 26',
    },
    'male': {
      'yellow handInHand': 'poseArmsFolded 34',
      'yellow hemInLeg': 'wallClimb 35, ledgeClimbUp 31, limitOverdrive 28',
    },
  },
  'low_work_cord_collar': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 26',
      'yellow armInTrunk': 'swimOut 42, ledgeQuickUp 37, ledgeJumpUp 29',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 27, poseArmOnHeadMirror 26',
      'yellow armInTrunk':
          'swimOut 55, ledgeQuickUp 54, ledgeJumpUp 45, robot 38, lie 37',
      'yellow hemInLeg':
          'wallClimb 47, kneelChildTalk 43, dramaCartwheel 39, '
          'kickHighRound 39, kickSideDouble 35, repairCrouch 30, '
          'shortDropBounce 30, limitOverdrive 28, shortSpinDrop 26',
    },
  },
  'low_work_doctor': {
    'female': {
      'yellow armInTrunk': 'swimOut 31, ledgeQuickUp 26',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInTrunk':
          'swimOut 44, ledgeQuickUp 43, ledgeJumpUp 35, robot 28, lie 27',
      'yellow hemInLeg':
          'wallClimb 39, kickHighRound 37, repairCrouch 32, '
          'shortDropBounce 32, kickSideDouble 29, hatchIn 28, '
          'limitOverdrive 28, kneelChildTalk 27',
    },
  },
  'low_work_hivis': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 49, ledgeQuickUp 44, ledgeJumpUp 36, lie 34, robot 32, '
          'ledgeJumpUpRun 31, ledgeQuickUpRun 30',
      'yellow hemInLeg':
          'wallClimb 37, emoSulk 34, kickSideDouble 29, repairCrouch 26',
    },
    'male': {
      'red armInTrunk': 'swimOut 61',
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'ledgeQuickUp 60, ledgeJumpUp 51, robot 44, lie 43, '
          'ledgeJumpUpRun 31',
      'yellow hemInLeg':
          'wallClimb 49, kickHighRound 41, shortDropBounce 40, '
          'kickSideDouble 35, kneelChildTalk 35, repairCrouch 29, '
          'limitOverdrive 28, boxPickUp 27, boxPutDown 27',
    },
  },
  'low_work_scrubs': {
    'female': {
      'yellow handInHand':
          'emoContentment 29, saikeireiFolded 29, emoShyness 28, '
          'emoStrainPucker 28, poseHemKick 28',
      'yellow hemInLeg': 'wallClimb 35',
    },
    'male': {
      'yellow hemInLeg':
          'wallClimb 46, kickHighRound 34, repairCrouch 32, '
          'kickSideDouble 31, partyCrawl 29, limitOverdrive 28',
    },
  },
  'low_work_shirt_long': {
    'female': {
      'yellow handInHand':
          'poseArmsFolded 27, emoContempt 26, emoUnimpressed 26',
    },
    'male': {
      'yellow armInTrunk': 'swimOut 32, ledgeQuickUp 30',
      'yellow handInHand': 'poseArmsFolded 29',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 30, ledgeClimbUp 28, '
          'limitOverdrive 28, partyCrawl 26',
    },
  },
  'low_work_shirt_short': {
    'female': {
      'yellow handInHand': 'poseHandsFront 34, poseHemKickMirror 32',
      'yellow hemInLeg': 'wallClimb 28',
    },
    'male': {
      'yellow handInHand': 'poseArmsFolded 28',
      'yellow hemInLeg':
          'wallClimb 41, partyCrawl 31, ledgeClimbUp 29, limitOverdrive 28, '
          'kickHighRound 27',
    },
  },
  'low_work_tunic': {
    'female': {
      'yellow handInHand':
          'emoContempt 27, emoUnimpressed 27, leanWall 27, poseArmsFolded 27',
      'yellow hemInLeg': 'wallClimb 27',
    },
    'male': {
      'yellow armInLeg': 'saikeireiFolded 32',
      'yellow hemInLeg':
          'wallClimb 41, kickHighRound 36, ledgeClimbUp 30, partyCrawl 30, '
          'limitOverdrive 28, repairCrouch 27, poseSitBack 26',
    },
  },
  'low_work_two_tone': {
    'female': {
      'yellow armInHead': 'poseArmOnHead 30, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 46, ledgeQuickUp 42, ledgeJumpUp 33, ledgeJumpUpRun 32, '
          'lie 28, robot 28',
    },
    'male': {
      'yellow armInHead': 'poseArmOnHead 29, poseArmOnHeadMirror 27',
      'yellow armInTrunk':
          'swimOut 59, ledgeQuickUp 57, ledgeJumpUp 49, lie 42, robot 42, '
          'ledgeJumpUpRun 34, sofaFlop 32',
      'yellow hemInLeg':
          'wallClimb 39, repairCrouch 34, kneelChildTalk 33, '
          'shortKickSpin 29, hatchIn 28, limitOverdrive 28, kickHighRound 27',
    },
  },
  'low_work_waistcoat': {
    'female': {
      'yellow handInHand':
          'emoContempt 39, emoHollowDread 39, emoUnimpressed 39, '
          'leanWall 39, poseArmsFolded 39, poseArmsFoldedMirror 39, '
          'poseHemKickMirror 29',
    },
    'male': {
      'yellow handInHand': 'standCrossedRock 44, standArmsCrossed 32',
      'yellow hemInLeg': 'limitOverdrive 28',
    },
  },
  'low_wrist_arm_guard': {'female': {}, 'male': {}},
  'low_wrist_buckled': {'female': {}, 'male': {}},
  'low_wrist_fishnet': {'female': {}, 'male': {}},
  'low_wrist_lace': {'female': {}, 'male': {}},
  'low_wrist_striped_warmers': {'female': {}, 'male': {}},
  'low_wrist_studded_cuffs': {'female': {}, 'male': {}},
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
