const fs = require('fs');
const images = require('images');

const MAX_VARIATIONS = 10;
const BASE_PATH = './fragments';
const SHADOW_PATH = `${BASE_PATH}/Shadow.png`;
const BACKGROUND_PATH = `${BASE_PATH}/backgrounds`;
const FACES_PATH = `${BASE_PATH}/faces`;
const GLASSES_PATH = `${BASE_PATH}/glasses`;
const SHELLS_PATH = `${BASE_PATH}/shells`;
const HATS_PATH = `${BASE_PATH}/hats`;

const generatedCombinations = {};

const readFilter = (path) => fs.readdirSync(path).filter((file) => file !== '.DS_Store');

const getRandomIndex = (lastIndex) => Math.floor(Math.random() * (Math.floor(lastIndex) + 1));

const generateRandomVariations = () => {
  let variations = 0;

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
  while (variations < MAX_VARIATIONS) {
    // Generate variations based on randomly-selected, unique indexes
    const backgroundIndex = getRandomIndex(backgroundsLastIndex);
    const faceIndex = getRandomIndex(facesLastIndex);
    const glassesIndex = getRandomIndex(glassesLastIndex);
    const hatIndex = getRandomIndex(hatsLastIndex);
    const shellIndex = getRandomIndex(shellsLastIndex);
    const comboIndex = `${backgroundIndex}-${faceIndex}-${glassesIndex}-${hatIndex}-${shellIndex}`;

    // Skip this iteration if the combination has already been generated
    if (generatedCombinations[comboIndex]) continue;

    // Otherwise, generate the image and add the combination to the generated combinations
    images(`${BACKGROUND_PATH}/${backgrounds[backgroundIndex]}`)
      .size(500)
      .draw(images(`${SHADOW_PATH}`), 0, 0)
      .draw(images(`${FACES_PATH}/${faces[faceIndex]}`), 0, 0)
      .draw(images(`${GLASSES_PATH}/${glasses[glassesIndex]}`), 0, 0)
      .draw(images(`${SHELLS_PATH}/${shells[shellIndex]}`), 0, 0)
      .draw(images(`${HATS_PATH}/${hats[hatIndex]}`), 0, 0)
      .save(`./test/${variations}.png`, { quality: 100 });

    generatedCombinations[comboIndex] = true;
    variations += 1;
  }
};

generateRandomVariations();
