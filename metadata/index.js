const fs = require('fs');

const BASE_PATH = './fragments';
const SHADOW_PATH = `${BASE_PATH}/Shadow.png`;
const BACKGROUND_PATH = `${BASE_PATH}/backgrounds`;
const FACES_PATH = `${BASE_PATH}/faces`;
const GLASSES_PATH = `${BASE_PATH}/glasses`;
const HATS_PATH = `${BASE_PATH}/hats`;
const SHELLS_PATTH = `${BASE_PATH}/shells`;

const readdir = (path, callback) => {
  return fs.readdir(path, (err, files) => {
    if (err) throw err;

    return files.forEach((file) => {
      if (file == '.DS_Store') return;

      return callback(file);
    });
  });
};
