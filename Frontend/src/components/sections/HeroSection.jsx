import { Link } from "react-router-dom";
import { ArrowRight, Leaf, Plus, ShieldCheck } from "lucide-react";
import Breadcrumbs from "../ui/Breadcrumbs";
import { marketingImage, medicineCopy, medicineImages } from "../../utils/medishop";

const HeroSection = ({ image, badge, heading, subtext, primaryLink = "/shops", primaryLabel = "Shop now", secondaryLink = "/about", secondaryLabel = "Our story", mode = "hero", children, imagePosition = "center", textAlign = "left", ready = true }) => {
  const isHome = mode === "hero";
  const heroImage = marketingImage(image, isHome ? medicineImages.hero : medicineImages.pharmacy);
  return (
    <section className={"medicine-hero " + (isHome ? "medicine-hero-home" : "medicine-hero-inner")}>
      <Plus className="hero-cross hero-cross-one" aria-hidden="true" /><Plus className="hero-cross hero-cross-two" aria-hidden="true" />
      <div className="page-x"><div className="page-inner medicine-hero-grid">
        <div className="medicine-hero-copy" style={{ textAlign }}>
          {!isHome && <Breadcrumbs items={[{ label: mode === "shop" ? "Shop" : mode === "about" ? "About us" : "Contact" }]} className="mb-6" />}
          <p className="medicine-eyebrow"><Leaf size={15} />{medicineCopy(badge?.label || (isHome ? "A little care, every day" : "Your wellness partner"))}</p>
          <h1>{medicineCopy(heading || (isHome ? "Most Popular Pharmacy Products" : "Care made simple"))}</h1>
          <p className="medicine-hero-description">{medicineCopy(subtext || "Discover herbal wellness, personal care and everyday health essentials. A healthier routine starts here.")}</p>
          {isHome && <div className="medicine-hero-actions"><Link to={primaryLink} className="medicine-button">{medicineCopy(primaryLabel)}<ArrowRight size={16} /></Link><Link to={secondaryLink} className="medicine-text-link">{medicineCopy(secondaryLabel)}<ArrowRight size={15} /></Link></div>}
          {isHome && <div className="hero-reassurance"><ShieldCheck size={17} /><span>Carefully selected. Delivered with care.</span></div>}
          {children}
        </div>
        <div className="medicine-hero-media"><div className="hero-image-orbit" />
          {ready && <img src={heroImage} alt={isHome ? "Herbal oils and everyday personal care essentials" : "Pharmacy and wellness essentials"} fetchPriority="high" style={{ objectPosition: imagePosition }} onError={(event) => { if (event.currentTarget.src !== medicineImages.medicine) event.currentTarget.src = medicineImages.medicine; }} />}
          {isHome && <div className="hero-care-note"><span><Leaf size={22} /></span><div><strong>Rooted in nature</strong><small>Made for your everyday</small></div></div>}
        </div>
      </div></div>
    </section>
  );
};
export default HeroSection;
