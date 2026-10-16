import { useState } from "react";
import { Link } from "react-router-dom";
import { useSelector } from "react-redux";
import { ArrowRight, Mail, Phone, MapPin } from "lucide-react";
import { BsFacebook, BsInstagram, BsTwitter, BsYoutube, BsLinkedin, BsPinterest, BsTiktok, BsWhatsapp } from "react-icons/bs";
import { subscribeNewsletterRequest } from "../../api/newsletterApi";
import { getCmsSection } from "../../utils/cms";
import { PharmacyServiceStrip } from "../sections/MedishopSections";
import { medicineCopy } from "../../utils/medishop";
import logo from "../../assets/medishop.svg";
const SOCIALS = { instagram: BsInstagram, facebook: BsFacebook, twitter: BsTwitter, x: BsTwitter, youtube: BsYoutube, linkedin: BsLinkedin, pinterest: BsPinterest, tiktok: BsTiktok, whatsapp: BsWhatsapp };
const FooterLinks = ({ title, links }) => <div className="medicine-footer-links"><h3>{title}</h3>{links.map(link => <Link key={link.path} to={link.path}>{link.name}</Link>)}</div>;
const Footer = () => {
  const { pages, storeInfo } = useSelector(state => state.site);
  const brand = getCmsSection(pages, "global_footer", "brand") || {};
  const newsletter = getCmsSection(pages, "global_footer", "newsletter") || {};
  const copyright = getCmsSection(pages, "global_footer", "copyright") || {};
  const socials = getCmsSection(pages, "global_footer", "socials")?.socials || [];
  const trustPoints = getCmsSection(pages, "global_footer", "trust_bar")?.trustPoints || [];
  const [email, setEmail] = useState("");
  const [status, setStatus] = useState("idle");
  const [message, setMessage] = useState("");
  const subscribe = async event => {
    event.preventDefault();
    if (status === "loading") return;
    setStatus("loading"); setMessage("");
    try { const response = await subscribeNewsletterRequest(email.trim()); setStatus("success"); setEmail(""); setMessage(response.data?.message || "You're subscribed!"); }
    catch (error) { setStatus("error"); setMessage(error.response?.data?.message || "We couldn't subscribe you. Please try again."); }
  };
  return <><PharmacyServiceStrip /><footer className="medicine-footer page-x"><div className="page-inner">
    {trustPoints.length > 0 && <div className="medicine-footer-trust">{trustPoints.map((point, index) => <span key={index}>{point.label}</span>)}</div>}
    <div className="medicine-footer-grid">
      <div className="medicine-footer-brand"><Link to="/" aria-label="Medishop home"><img src={logo} alt="Medishop" /></Link><p>{medicineCopy(brand.tagline || "Herbal wellness and everyday health essentials. A little care for you and the people you love.")}</p><div className="medicine-footer-socials">{socials.map(({ platform, url }) => { const Icon = SOCIALS[String(platform).toLowerCase()]; return Icon && url ? <a key={platform + url} href={url} target="_blank" rel="noopener noreferrer" aria-label={platform}><Icon size={16} /></a> : null; })}</div></div>
      <FooterLinks title="Explore" links={[{ name: "Shop all", path: "/shops" }, { name: "About Medishop", path: "/about" }, { name: "My wishlist", path: "/wishlist" }, { name: "My orders", path: "/orders" }]} />
      <FooterLinks title="How can we help?" links={[{ name: "Contact us", path: "/contact" }, { name: "FAQs", path: "/faq" }, { name: "Shipping & returns", path: "/shipping-returns" }, { name: "Start a return", path: "/returns" }]} />
      <div className="medicine-footer-contact"><h3>Let's stay in touch</h3>{storeInfo.phone && <a href={"tel:" + storeInfo.phone}><Phone size={17} />{storeInfo.phone}</a>}{storeInfo.supportEmail && <a href={"mailto:" + storeInfo.supportEmail}><Mail size={17} />{storeInfo.supportEmail}</a>}{storeInfo.address && <p><MapPin size={17} />{storeInfo.address}</p>}<p>{newsletter.subtitle || "New essentials and store offers, straight to your inbox."}</p><form onSubmit={subscribe}><label htmlFor="footer-newsletter" className="sr-only">Email address</label><input id="footer-newsletter" type="email" required placeholder={newsletter.placeholder || "Your email address"} value={email} onChange={event => setEmail(event.target.value)} /><button type="submit" disabled={status === "loading"} aria-label={status === "loading" ? "Subscribing" : newsletter.buttonLabel || "Subscribe"}><ArrowRight size={19} /></button></form>{message && <p role={status === "error" ? "alert" : "status"}>{message}</p>}</div>
    </div>
    <div className="medicine-footer-bottom"><p>{copyright.text || "? " + new Date().getFullYear() + " Medishop. All rights reserved."}</p><div><Link to="/privacy-policy">Privacy policy</Link><Link to="/terms-of-service">Terms of use</Link><Link to="/cookie-settings">Cookie settings</Link></div></div>
  </div></footer></>;
};
export default Footer;
