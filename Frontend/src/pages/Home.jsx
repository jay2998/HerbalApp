import { Fragment } from "react";
import { useSelector } from "react-redux";
import HeroSection from "../components/sections/HeroSection";
import ProductSection from "../components/sections/ProductSection";
import BestSeller from "../components/sections/BestSeller";
import { PharmacyCategories, PharmacyNewsletter, PharmacyOffers, PharmacyCareBanner, PharmacyReviews } from "../components/sections/MedishopSections";
import { useCmsReady } from "../utils/cms";
import { presentMarketing, marketingImage, medicineImages } from "../utils/medishop";
import { resolveImg } from "../utils/resolveImg";

const sectionComponents = { "new-arrivals": ProductSection, "brand-film": PharmacyCareBanner, "best-sellers": BestSeller, collections: PharmacyOffers, reviews: PharmacyReviews };
const Home = () => {
  const { hero: rawHero, sections } = useSelector(state => state.site);
  const ready = useCmsReady();
  const hero = presentMarketing(rawHero);
  const visible = sections.filter(section => section.isVisible);
  return <div className="medicine-home">
    {hero.isVisible && <HeroSection mode="hero" ready={ready} image={marketingImage(resolveImg(hero.image), medicineImages.hero)} imagePosition={hero.imagePosition} textAlign={hero.textAlign} badge={{ label: hero.badge }} heading={hero.heading} subtext={hero.subtext} primaryLabel={hero.primaryLabel} primaryLink={hero.primaryLink} secondaryLabel={hero.secondaryLabel} secondaryLink={hero.secondaryLink} />}
    {ready && <PharmacyCategories />}
    {ready && visible.map(section => {
      const Section = sectionComponents[section.id];
      if (!Section) return null;
      return <Fragment key={section.id}><Section />{section.id === "new-arrivals" && <PharmacyNewsletter />}</Fragment>;
    })}
  </div>;
};
export default Home;
