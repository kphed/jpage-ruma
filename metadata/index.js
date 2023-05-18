const fs = require('fs');
const images = require('images');

const MAX_VARIATIONS = 20_000;
const BASE_PATH = './fragments';
const SHADOW_PATH = `${BASE_PATH}/Shadow.png`;
const BACKGROUND_PATH = `${BASE_PATH}/backgrounds`;
const FACES_PATH = `${BASE_PATH}/faces`;
const GLASSES_PATH = `${BASE_PATH}/glasses`;
const SHELLS_PATH = `${BASE_PATH}/shells`;
const HATS_PATH = `${BASE_PATH}/hats`;

const generateImages = () => {
  let variations = 0;
  const backgrounds = fs.readdirSync(BACKGROUND_PATH).filter((file) => file !== '.DS_Store');
  const faces = fs.readdirSync(FACES_PATH).filter((file) => file !== '.DS_Store');
  const glasses = fs.readdirSync(GLASSES_PATH).filter((file) => file !== '.DS_Store');
  const hats = fs.readdirSync(HATS_PATH).filter((file) => file !== '.DS_Store');
  const shells = fs.readdirSync(SHELLS_PATH).filter((file) => file !== '.DS_Store');

  backgrounds.forEach((background) => {
    faces.forEach((face) => {
      glasses.forEach((glass) => {
        shells.forEach((shell) => {
          hats.forEach((hat) => {
            // Stop producing images if we've reached the max
            if (variations === MAX_VARIATIONS) return;

            images(`${BACKGROUND_PATH}/${background}`)
              .size(500)
              .draw(images(`${SHADOW_PATH}`), 0, 0)
              .draw(images(`${FACES_PATH}/${face}`), 0, 0)
              .draw(images(`${GLASSES_PATH}/${glass}`), 0, 0)
              .draw(images(`${SHELLS_PATH}/${shell}`), 0, 0)
              .draw(images(`${HATS_PATH}/${hat}`), 0, 0)
              .save(`./test/${variations}.png`, { quality: 100 });

            variations += 1;
          });
        });
      });
    });
  });
};

generateImages();
