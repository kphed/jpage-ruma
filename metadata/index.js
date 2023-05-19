const fs = require('fs');
const images = require('images');

const MAX_VARIATIONS_1 = 8;
const MAX_VARIATIONS_2 = 2;
const BASE_PATH = './fragments';
const SHADOW_PATH = `${BASE_PATH}/Shadow.png`;
const BACKGROUND_PATH = `${BASE_PATH}/backgrounds`;
const FACES_PATH = `${BASE_PATH}/faces`;
const GLASSES_PATH = `${BASE_PATH}/glasses`;
const SHELLS_PATH = `${BASE_PATH}/shells`;
const HATS_PATH = `${BASE_PATH}/hats`;
const COSTUMES_PATH = `${BASE_PATH}/costumes`;
const VARIANTS_1_PATH = './variants_1';
const VARIANTS_2_PATH = './variants_2';
const TRAIT_TYPES = ['Background', 'Face', 'Glasses', 'Hat', 'Body'];
const TRAIT_TYPE_VALUES = {
  Background: [
    'Tranquil Blizzard',
    'Cherry Blossoms',
    'Dank Cave',
    'Quiet Cityscape',
    'Secret Forest',
    'The Gateway',
    'Fiery Mountains',
    'Rude Sandstorm',
  ],
  Face: [
    'Bitcoin Maxi',
    'Blank',
    'Classic',
    'Deathly',
    'Doge',
    'Frog',
    'Cheerful',
    'Lucky Cat',
    'Mad',
    'Old',
    'Panda',
    'Single Puncher',
    'Solemn Rocker',
    'Surpised',
    'Builder Toy',
  ],
  Glasses: ['Bitcoin Maxi', '3-D', 'Ethereum Maxi', 'None'],
  Hat: [
    'Child Alien',
    'Bitcoin Maxi',
    'Gigabrain',
    'Space Cowboy',
    'Tiny Crown',
    'Ethereum Maxi',
    'Tippable Fedora',
    'Frog',
    'None',
    'Non-Poisonous Shroom',
    'Pirate King',
    'Plumber - Green',
    'Plumber - Purple',
    'Plumber - Red',
    'Plumber - Yellow',
    'Classic',
    'Samurai - Black',
    'Samurai - Green',
    'Samurai - Pink',
    'Samurai - Purple',
    'Samurai - Red',
    'Samurai - White',
    'Samurai - Yellow',
    'Snappy Sombrero',
    'Broken Toaster',
  ],
  Body: [
    'Classic - Black',
    'Classic - Green',
    'Classic - Pink',
    'Classic - Purple',
    'Classic - Red',
    'Classic - White',
    'Classic - Yellow',
    'Eskimo - Black',
    'Eskimo - Green',
    'Eskimo - Pink',
    'Eskimo - Purple',
    'Eskimo - Red',
    'Eskimo - White',
    'Eskimo - Yellow',
    'Ninja - Black',
    'Ninja - Green',
    'Ninja - Pink',
    'Ninja - Purple',
    'Ninja - Red',
    'Ninja - White',
    'Ninja - Yellow',
    'Plumber - Green',
    'Plumber - Purple',
    'Plumber - Red',
    'Plumber - Yellow',
    'Samurai - Black',
    'Samurai - Green',
    'Samurai - Pink',
    'Samurai - Purple',
    'Samurai - Red',
    'Samurai - White',
    'Samurai - Yellow',
    'Tracksuit - Black',
    'Tracksuit - Green',
    'Tracksuit - Pink',
    'Tracksuit - Purple',
    'Tracksuit - Red',
    'Tracksuit - White',
    'Tracksuit - Yellow',
    'Pajamas - Black',
    'Pajamas - Green',
    'Pajamas - Pink',
    'Pajamas - Purple',
    'Pajamas - Red',
    'Pajamas - White',
    'Pajamas - Yellow',
    'Plumber - Black',
    'Plumber - Pink',
    'Plumber - White',
    'Powersuit - Black',
    'Powersuit - Green',
    'Powersuit - Pink',
    'Powersuit - Purple',
    'Powersuit - Red',
    'Powersuit - White',
    'Powersuit - Yellow',
    'Superhero - Black',
    'Superhero - Green',
    'Superhero - Pink',
    'Superhero - Purple',
    'Superhero - Red',
    'Superhero - White',
    'Superhero - Yellow',
  ],
};

let imageId = 0;

const generatedCombinations = {};

const readFilter = (path) => fs.readdirSync(path).filter((file) => file !== '.DS_Store');

const getRandomIndex = (lastIndex) => Math.floor(Math.random() * (Math.floor(lastIndex) + 1));

const generateAttributes = (comboIndex) =>
  comboIndex.split('-').map((v, i) => {
    const traitType = TRAIT_TYPES[i];

    return {
      trait_type: traitType,
      value: TRAIT_TYPE_VALUES[traitType][v],
    };
  });

const generateRandomVariations = () => {
  let variations = 0;

  // Create the directory which these variants will be generated in if it does not exist
  if (!fs.existsSync(VARIANTS_1_PATH)) {
    fs.mkdirSync(VARIANTS_1_PATH);
  }

  // Retrieve filenames for each NFT part
  const backgrounds = readFilter(BACKGROUND_PATH);
  const faces = readFilter(FACES_PATH);
  const glasses = readFilter(GLASSES_PATH);
  const hats = readFilter(HATS_PATH);
  const shells = readFilter(SHELLS_PATH);

  // Compute last indexes and store to prevent redundancy
  const backgroundsLastIndex = backgrounds.length - 1;
  const facesLastIndex = faces.length - 1;
  const glassesLastIndex = glasses.length - 1;
  const hatsLastIndex = hats.length - 1;
  const shellsLastIndex = shells.length - 1;

  // Continue looping until adequate variations have been generated
  while (variations < MAX_VARIATIONS_1) {
    // Generate variations based on randomly-selected, unique indexes
    const backgroundIndex = getRandomIndex(backgroundsLastIndex);
    const faceIndex = getRandomIndex(facesLastIndex);
    const glassesIndex = getRandomIndex(glassesLastIndex);
    const hatIndex = getRandomIndex(hatsLastIndex);
    const shellIndex = getRandomIndex(shellsLastIndex);
    const comboIndex = `${backgroundIndex}-${faceIndex}-${glassesIndex}-${hatIndex}-${shellIndex}`;

    // Skip this iteration if the combination has already been generated
    if (generatedCombinations[comboIndex]) continue;

    console.log(generateAttributes(comboIndex), '\n');

    // Otherwise, generate the image and add the combination to the generated combinations
    images(`${BACKGROUND_PATH}/${backgrounds[backgroundIndex]}`)
      .size(500)
      .draw(images(`${SHADOW_PATH}`), 0, 0)
      .draw(images(`${FACES_PATH}/${faces[faceIndex]}`), 0, 0)
      .draw(images(`${GLASSES_PATH}/${glasses[glassesIndex]}`), 0, 0)
      .draw(images(`${SHELLS_PATH}/${shells[shellIndex]}`), 0, 0)
      .draw(images(`${HATS_PATH}/${hats[hatIndex]}`), 0, 0)
      .save(`./variants_1/${imageId}.png`, { quality: 100 });

    generatedCombinations[comboIndex] = true;
    variations += 1;
    imageId += 1;
  }
};

const generateRandomVariationsNoGlassesNoHat = () => {
  let variations = 0;

  // Create the directory which these variants will be generated in if it does not exist
  if (!fs.existsSync(VARIANTS_2_PATH)) {
    fs.mkdirSync(VARIANTS_2_PATH);
  }

  // Retrieve filenames for each NFT part
  const backgrounds = readFilter(BACKGROUND_PATH);
  const faces = readFilter(FACES_PATH);
  const costumes = readFilter(COSTUMES_PATH);

  // Compute last indexes and store to prevent redundancy
  const backgroundsLastIndex = backgrounds.length - 1;
  const facesLastIndex = faces.length - 1;
  const costumesLastIndex = costumes.length - 1;

  // Continue looping until adequate variations have been generated
  while (variations < MAX_VARIATIONS_2) {
    // Generate variations based on randomly-selected, unique indexes
    const backgroundIndex = getRandomIndex(backgroundsLastIndex);
    const faceIndex = getRandomIndex(facesLastIndex);
    const costumeIndex = getRandomIndex(costumesLastIndex);

    // Preserve glasses and hat indexes in order to function properly with metadata
    const comboIndex = `${backgroundIndex}-${faceIndex}-3-3-${costumeIndex}`;

    // Skip this iteration if the combination has already been generated
    if (generatedCombinations[comboIndex]) continue;

    // Otherwise, generate the image and add the combination to the generated combinations
    images(`${BACKGROUND_PATH}/${backgrounds[backgroundIndex]}`)
      .size(500)
      .draw(images(`${SHADOW_PATH}`), 0, 0)
      .draw(images(`${FACES_PATH}/${faces[faceIndex]}`), 0, 0)
      .draw(images(`${COSTUMES_PATH}/${costumes[costumeIndex]}`), 0, 0)
      .save(`./variants_2/${imageId}.png`, { quality: 100 });

    generatedCombinations[comboIndex] = true;
    variations += 1;
    imageId += 1;
  }
};

generateRandomVariations();
generateRandomVariationsNoGlassesNoHat();
