// Presentation defaults only. Catalog records, IDs and API requests remain intact.
const photo = (id, width = 1000) => `https://images.unsplash.com/${id}?auto=format&fit=crop&w=${width}&q=85`;
export const medicineImages = {
  hero: photo("photo-1608571423902-eed4a5ad8108", 1600),
  herbs: photo("photo-1732377449036-3ee4212b2057"),
  medicine: photo("photo-1584308666744-24d5c474f2ae"),
  supplements: photo("photo-1639772823849-6efbd173043c"),
  masks: photo("photo-1584634731339-252c581abfc5"),
  care: photo("photo-1556229010-6c3f2c9ca5f8"),
  pharmacy: photo("photo-1576602976047-174e57a47881", 1600),
  thermometer: photo("photo-1615486511473-4e83867c9516"),
  monitor: photo("photo-1714642596931-2293df25c4a3"),
};

// Replace the previous theme's stock photos at render time, including catalog
// thumbnails in carts, order history and admin. Uploaded assets are untouched.
const stockImageReplacements = {
  "photo-1541643600914-78b084683601": medicineImages.hero,
  "photo-1594035910387-fea47794261f": medicineImages.medicine,
  "photo-1615634260167-c8cdede054de": medicineImages.herbs,
  "photo-1592945403244-b3fbafd7f539": medicineImages.pharmacy,
  "photo-1563170351-be82bc888aa4": medicineImages.supplements,
  "photo-1523293182086-7651a899d37f": medicineImages.masks,
  "photo-1585386959984-a41552231693": medicineImages.care,
  "photo-1590736969955-71cc94901144": medicineImages.herbs,
  "photo-1557170334-a9632e77c6e4": medicineImages.thermometer,
  "photo-1595425970377-c9703cf48b6d": medicineImages.monitor,
  "photo-1608528577891-eb055944f2e7": medicineImages.medicine,
  "photo-1619994403073-2cec844b8e63": medicineImages.hero,
  "photo-1547887538-e3a2f32cb1cc": medicineImages.supplements,
};
export const stockMedicineImage = (url) => {
  if (!String(url).startsWith("https://images.unsplash.com/")) return url;
  const photoId = String(url).match(/photo-[^?/#]+/)?.[0];
  return stockImageReplacements[photoId] || url;
};

// The former stock photography is replaced in marketing sections only.
// Custom CMS uploads and real product photos are always kept.
const legacyPhotos = /photo-(1541643600914-78b084683601|1594035910387-fea47794261f|1563170351-be82bc888aa4|1523293182086-7651a899d37f|1590736969955-71cc94901144|1585386959984-a41552231693|1557170334-a9632e77c6e4|1619994403073-2cec844b8e63|1547887538-e3a2f32cb1cc|1592945403244-b3fbafd7f539|1615634260167-c8cdede054de|1595425970377-c9703cf48b6d|1608528577891-eb055944f2e7)/i;
export const marketingImage = (url, fallback = medicineImages.hero) => !url || legacyPhotos.test(url) ? fallback : url;

// Translate old marketing copy at the display boundary without persisting it
// or changing CMS schemas, catalog names, links, prices or submitted payloads.
const COPY_REPLACEMENTS = {
  "A scent that stays with you": "Most Popular Pharmacy Products",
  "New Signature scents 2026": "Herbal wellness & everyday care",
  "Discover fine fragrances layered with memorable notes and made for the moments that matter most.": "Explore herbal wellness, personal care and everyday health essentials, all in one place.",
  "New scents in our latest drop": "Featured Products",
  "Our signature best-selling scents": "Everyday favourites",
  "Find your signature scent": "Your everyday wellness essentials",
  "Crafting Fine Fragrance": "Rooted in nature. Made for everyday care.",
  "A fragrance for every memory": "A little care goes a long way.",
  "We create expressive, long-lasting scents from nuanced notes and treasured ingredients—made to become part of your signature.": "Discover herbal wellness and personal care essentials for a thoughtful everyday routine.",
  "Long-lasting fragrances, oud and attars — crafted to become part of your signature.": "Herbal wellness, personal care and health essentials, thoughtfully selected for your daily routine.",
  "Woody & Oud": "Herbal Essentials", "Floral": "Personal Care", "Fresh & Citrus": "Everyday Essentials",
  "Deep, warm": "Naturally simple.", "oud collection": "Herbal wellness.",
  "Radiant floral": "Care for yourself.", "compositions": "Every day.", "Bright everyday": "Little essentials.", "fresh scents": "Better routines.",
};
export const medicineCopy = (value) => (COPY_REPLACEMENTS[String(value || "")] || String(value || ""))
  .replace(/Zee\s?Scents/gi, "Medishop")
  .replace(/fine fragrances?/gi, "herbal wellness")
  .replace(/fragrances?/gi, (word) => /^[A-Z]/.test(word) ? "Wellness" : "wellness essentials")
  .replace(/perfumes?/gi, "wellness products")
  .replace(/signature scents?/gi, "everyday wellness")
  .replace(/scents?/gi, "care")
  .replace(/oud and attars/gi, "herbal and personal care essentials");

const COPY_KEYS = new Set(["badge", "badgeLabel", "badgeText", "label", "title", "title1", "title2", "heading", "subtext", "subtitle", "content", "description", "text", "tagline", "primaryLabel", "secondaryLabel", "ctaLabel", "wearType", "question", "answer", "name"]);
const IMAGE_KEYS = new Set(["image", "background_image", "banner_image", "hero_image", "style01", "style02"]);
export const presentMarketing = (value) => {
  if (Array.isArray(value)) return value.map(presentMarketing);
  if (!value || typeof value !== "object") return value;
  return Object.fromEntries(Object.entries(value).map(([key, item]) => [key,
    typeof item === "string" && COPY_KEYS.has(key) ? medicineCopy(item)
      : typeof item === "string" && IMAGE_KEYS.has(key) && item ? marketingImage(item)
        : typeof item === "object" ? presentMarketing(item) : item,
  ]));
};
