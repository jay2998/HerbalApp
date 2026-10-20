import { useState } from "react";
import { Link } from "react-router-dom";
import { BookOpen, Clock } from "lucide-react";
import { blogs } from "../data/blogs";
import PageHeader from "../components/layout/PageHeader";

const Blog = () => {
  const [query, setQuery] = useState("");

  const filtered = blogs.filter(
    (post) =>
      post.title.toLowerCase().includes(query.toLowerCase()) ||
      post.category.toLowerCase().includes(query.toLowerCase()) ||
      post.desc.toLowerCase().includes(query.toLowerCase()),
  );

  return (
    <section className="page-section min-h-screen bg-white">
      <div className="page-inner">
        <PageHeader
          eyebrow="Journal"
          breadcrumbs={[{ label: "Blog" }]}
          title="Wellness Journal"
          subtitle="Stories, tips and rituals from the Medishop team."
        />

        {/* Search */}
        <div className="mb-10">
          <label className="relative w-full max-w-md block">
            <BookOpen size={16} className="pointer-events-none absolute left-4 top-1/2 -translate-y-1/2 text-black/35" />
            <input
              type="search"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
              placeholder="Search posts…"
              className="w-full rounded-full border border-black/10 py-3 pl-11 pr-10 text-sm text-black outline-none transition focus:border-black/40"
            />
          </label>
        </div>

        {/* Posts */}
        <div className="grid gap-10 sm:grid-cols-2 lg:grid-cols-3">
          {filtered.map((post) => (
            <article key={post.slug} className="group rounded-2xl border border-black/6 bg-white overflow-hidden hover:border-black/15 transition">
              <div className="relative aspect-video overflow-hidden">
                <img src={post.img} alt={post.title} className="h-full w-full object-cover group-hover:scale-105 transition duration-500" />
                <span className="absolute left-3 top-3 rounded-full bg-white px-2.5 py-0.5 text-[11px] font-medium tracking-wide text-black shadow-sm">
                  {post.category}
                </span>
              </div>
              <div className="p-5">
                <div className="flex items-center gap-2 text-xs text-black/45 mb-3">
                  <Clock size={13} />
                  <span>{post.read}</span>
                  <span>{post.date}</span>
                </div>
                <Link to={`/blog/${post.slug}`} className="block">
                  <h3 className="text-lg font-medium leading-tight text-black group-hover:text-black/75">{post.title}</h3>
                </Link>
                <p className="mt-2 text-sm text-black/60 leading-relaxed">{post.desc}</p>
              </div>
            </article>
          ))}
          {filtered.length === 0 && (
            <div className="col-span-full flex flex-col items-center gap-3 rounded-2xl bg-[#f7fbfa] px-6 py-16 text-center">
              <BookOpen size={28} className="text-black/25" />
              <p className="text-sm font-medium text-black">No posts match your search</p>
              <p className="max-w-xs text-sm text-black/45">Try a different keyword.</p>
            </div>
          )}
        </div>
      </div>
    </section>
  );
};

export default Blog;
