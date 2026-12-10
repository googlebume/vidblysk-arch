// Original code from https://github.com/koeqaife/hyprland-material-you
// Original code license: GPLv3
// Translated to Js from Cython with an LLM and reviewed

function min3(a, b, c) {
    return a < b && a < c ? a : b < c ? b : c;
}

function max3(a, b, c) {
    return a > b && a > c ? a : b > c ? b : c;
}

function min2(a, b) {
    return a < b ? a : b;
}

function max2(a, b) {
    return a > b ? a : b;
}

function levenshteinDistance(s1, s2) {
    let len1 = s1.length;
    let len2 = s2.length;

    if (len1 === 0) return len2;
    if (len2 === 0) return len1;

    if (len2 > len1) {
        [s1, s2] = [s2, s1];
        [len1, len2] = [len2, len1];
    }

    let prev = new Array(len2 + 1);
    let curr = new Array(len2 + 1);

    for (let j = 0; j <= len2; j++) {
        prev[j] = j;
    }

    for (let i = 1; i <= len1; i++) {
        curr[0] = i;
        for (let j = 1; j <= len2; j++) {
            let cost = s1[i - 1] === s2[j - 1] ? 0 : 1;
            curr[j] = min3(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost);
        }
        [prev, curr] = [curr, prev];
    }

    return prev[len2];
}

function partialRatio(shortS, longS) {
    let lenS = shortS.length;
    let lenL = longS.length;
    let best = 0.0;

    if (lenS === 0) return 1.0;

    for (let i = 0; i <= lenL - lenS; i++) {
        let sub = longS.slice(i, i + lenS);
        let dist = levenshteinDistance(shortS, sub);
        let score = 1.0 - (dist / lenS);
        if (score > best) best = score;
    }

    return best;
}

function computeScore(s1, s2) {
    if (s1 === s2) return 1.0;

    let dist = levenshteinDistance(s1, s2);
    let maxLen = max2(s1.length, s2.length);
    if (maxLen === 0) return 1.0;

    let full = 1.0 - (dist / maxLen);
    let part = s1.length < s2.length ? partialRatio(s1, s2) : partialRatio(s2, s1);

    let score = 0.85 * full + 0.15 * part;

    if (s1 && s2 && s1[0] !== s2[0]) {
        score -= 0.05;
    }

    let lenDiff = Math.abs(s1.length - s2.length);
    if (lenDiff >= 3) {
        score -= 0.05 * lenDiff / maxLen;
    }

    let commonPrefixLen = 0;
    let minLen = min2(s1.length, s2.length);
    for (let i = 0; i < minLen; i++) {
        if (s1[i] === s2[i]) {
            commonPrefixLen++;
        } else {
            break;
        }
    }
    score += 0.02 * commonPrefixLen;

    if (s1.includes(s2) || s2.includes(s1)) {
        score += 0.06;
    }

    return Math.max(0.0, Math.min(1.0, score));
}

function computeTextMatchScore(s1, s2) {
    if (s1 === s2) return 1.0;

    let dist = levenshteinDistance(s1, s2);
    let maxLen = max2(s1.length, s2.length);
    if (maxLen === 0) return 1.0;

    let full = 1.0 - (dist / maxLen);
    let part = s1.length < s2.length ? partialRatio(s1, s2) : partialRatio(s2, s1);

    let score = 0.4 * full + 0.6 * part;

    let lenDiff = Math.abs(s1.length - s2.length);
    if (lenDiff >= 10) {
        score -= 0.02 * lenDiff / maxLen;
    }

    let commonPrefixLen = 0;
    let minLen = min2(s1.length, s2.length);
    for (let i = 0; i < minLen; i++) {
        if (s1[i] === s2[i]) {
            commonPrefixLen++;
        } else {
            break;
        }
    }
    score += 0.01 * commonPrefixLen;

    if (s1.includes(s2) || s2.includes(s1)) {
        score += 0.2;
    }

    return Math.max(0.0, Math.min(1.0, score));
}

const ukrainianKeys = "йцукенгшщзхїґфівапролджєячсмитьбю";
const latinKeys = "qwertyuiop[]\\asdfghjkl;'zxcvbnm,.";
const latinOfUkrainian = new Map(Array.from(ukrainianKeys, (letter, i) => [letter, latinKeys[i]]));

// Lowercase text as the keys it is typed with, so "ізщешан" typed in the wrong layout is the same as "spotify"
function toKeys(text) {
    return text.toLowerCase().replace(/[а-яіїєґ]/g, letter => latinOfUkrainian.get(letter) ?? letter);
}

// Search that forgives typos and the wrong layout

const separators = /[\s!-\/:-@\[-`{-~«»“”„…–—‑·•]+/g;

// Words of a text as keys. Punctuation goes before that, because some Ukrainian letters share their keys with it
function keyWords(text) {
    return toKeys(text.replace(/['’ʼ]/g, "").replace(separators, " ")).split(" ").filter(word => word);
}

// How well a word fits a text that has a space on both ends: a whole word, the start of a word, inside of a word
function fit(text, word) {
    return !text.includes(word) ? 0 : text.includes(` ${word} `) ? 4 : text.includes(` ${word}`) ? 3 : 1;
}

// Edits between a word and the closest start of another one, swapped neighbours are one edit. More than max is Infinity
function prefixDistance(word, other, max) {
    let missing = 0; // Each letter that isn't there is an edit. Most words end here, which is much faster than the table below
    for (const letter of word) if (!other.includes(letter) && ++missing > max) return Infinity;
    const width = min2(other.length, word.length + max);
    let beforePrev = [], prev = [], curr = [];
    for (let j = 0; j <= width; j++) prev[j] = j;
    for (let i = 1; i <= word.length; i++) {
        let best = curr[0] = i;
        for (let j = 1; j <= width; j++) {
            let edits = word[i - 1] === other[j - 1] ? prev[j - 1] : 1 + min3(prev[j], curr[j - 1], prev[j - 1]);
            if (i > 1 && j > 1 && word[i - 1] === other[j - 2] && word[i - 2] === other[j - 1])
                edits = min2(edits, beforePrev[j - 2] + 1);
            curr[j] = edits;
            best = min2(best, edits);
        }
        if (best > max) return Infinity;
        [beforePrev, prev, curr] = [prev, curr, beforePrev];
    }
    return Math.min(...prev.slice(0, width + 1));
}

// Items whose text has every word of the query, best first: as typed, then in the other layout, then with typos.
// Each next kind is looked for only if the ones before it found no words that start like the typed ones, so a correctly
// typed query brings no lookalikes
function search(items, query, textOf = item => item) {
    const typed = query.toLowerCase().split(/\s+/).filter(word => word);
    if (typed.length === 0) return Array.from(items);
    // Only the separators that are not letters in the other layout
    const keys = query.toLowerCase().replace(/[’ʼ]/g, "").replace(/([а-яіїєґ])'(?=[а-яіїєґ])/g, "$1")
        .split(/[\s\-_\/]+/).filter(word => word).map(toKeys);
    const allowed = keys.map(word => word.length < 4 || /\d/.test(word) ? 0 : word.length < 8 ? 1 : 2);

    // Sum over the words of the query, 0 if one of them doesn't fit
    const all = (words, scoreOf) => {
        let sum = 0;
        for (let i = 0; i < words.length; i++) {
            const score = scoreOf(words[i], i);
            if (!(score > 0)) return 0;
            sum += score;
        }
        return sum;
    };
    const found = [], taken = []; // Items in the order of the result, and which indexes are there
    const add = scoreOf => { // Returns the best score
        const rows = [];
        items.forEach((item, index) => {
            const score = taken[index] ? 0 : scoreOf(item, index);
            if (score > 0) rows.push({ index, score });
        });
        rows.sort((a, b) => b.score - a.score || a.index - b.index).forEach(row => {
            taken[row.index] = true;
            found.push(items[row.index]);
        });
        return rows[0]?.score ?? 0;
    };

    const phrase = typed.join(" ");
    const exact = add(item => {
        const text = ` ${textOf(item).toLowerCase()} `;
        const score = all(typed, word => fit(text, word));
        return score && text.startsWith(` ${phrase}`) ? score + 2 : score;
    });
    if (exact >= 3 * typed.length || keys.length === 0) return found;

    const texts = [];
    const layout = add((item, index) => {
        texts[index] = keyWords(textOf(item));
        const text = ` ${texts[index].join(" ")} `;
        return all(keys, word => { // One or two letters are inside of almost any word
            const score = fit(text, word);
            return word.length < 3 && score < 3 ? 0 : score;
        });
    });
    if (layout >= 3 * keys.length || !allowed.some(edits => edits > 0)) return found;

    const similarity = (word, other, max) => {
        if (other === word) return 10;
        if (other.startsWith(word)) return 9;
        if (max === 0 || other.length < word.length - max) return 0;
        const edits = prefixDistance(word, other, max);
        // The closer in length, the more likely it is the word that was meant
        return edits > max ? 0 : 8 - 3 * edits - min2(Math.abs(other.length - word.length), 9) / 10;
    };
    add((item, index) => all(keys, (word, i) => {
        let best = 0;
        for (const other of texts[index]) {
            best = max2(best, similarity(word, other, allowed[i]));
        }
        return best;
    }));
    return found;
}
