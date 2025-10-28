#!/usr/bin/env bash
set -euo pipefail

# Edit this if you prefer HTTPS remote:
REPO_SSH="git@github.com:Teezuss/SkillSwap.git"
WORKDIR="$(pwd)/SkillSwap_local"

echo "Working directory: $WORKDIR"
mkdir -p "$WORKDIR"
cd "$WORKDIR"

# If repo exists remote/locally, try to clone; if clone fails (e.g., empty repo), init and add remote
if [ ! -d ".git" ]; then
  if git ls-remote "$REPO_SSH" &>/dev/null; then
    echo "Cloning remote repository..."
    git clone "$REPO_SSH" . || true
  fi
fi

if [ ! -d ".git" ]; then
  echo "Initializing local git repo and adding remote..."
  git init
  git remote add origin "$REPO_SSH"
fi

# Ensure we have a main branch
git fetch origin main || true
git checkout -B main

# Create directories
mkdir -p app pages components pages/api pages/api/user-skills src/utils

# Write canonical homepage (app/page.jsx)
cat > app/page.jsx <<'EOF'
"use client";

import { useState, useEffect, useCallback, useMemo } from "react";
import Link from "next/link";
import useUser from "@/utils/useUser";
import {
  Search,
  Users,
  BookOpen,
  Star,
  ArrowRight,
  Sparkles,
  User,
  ChevronDown,
  LogOut,
} from "lucide-react";

export default function HomePage() {
  const [skills, setSkills] = useState([]);
  const [searchTerm, setSearchTerm] = useState("");
  const [debouncedSearch, setDebouncedSearch] = useState("");
  const [selectedCategory, setSelectedCategory] = useState("");
  const [featuredTeachers, setFeaturedTeachers] = useState([]);
  const [showProfileMenu, setShowProfileMenu] = useState(false);
  const [stats, setStats] = useState({
    activeLearnersDisplay: "Loading...",
    averageRatingDisplay: "Loading...",
    skillsCount: 0,
    loading: true,
  });

  const { data: user, loading: userLoading } = useUser();

  // Debounce search input
  useEffect(() => {
    const t = setTimeout(() => setDebouncedSearch(searchTerm.trim()), 300);
    return () => clearTimeout(t);
  }, [searchTerm]);

  const fetchSkills = useCallback(async () => {
    try {
      const response = await fetch("/api/skills");
      if (response.ok) {
        const data = await response.json();
        setSkills(data || []);
      }
    } catch (error) {
      console.error("Error fetching skills:", error);
    }
  }, []);

  const fetchFeaturedTeachers = useCallback(async () => {
    try {
      const response = await fetch("/api/user-skills/teaching?limit=6");
      if (response.ok) {
        const data = await response.json();
        setFeaturedTeachers(data || []);
      }
    } catch (error) {
      console.error("Error fetching teachers:", error);
    }
  }, []);

  const fetchStats = useCallback(async () => {
    try {
      const response = await fetch("/api/stats");
      if (response.ok) {
        const data = await response.json();
        setStats({
          ...data,
          loading: false,
        });
      } else {
        setStats((prev) => ({ ...prev, loading: false }));
      }
    } catch (error) {
      console.error("Error fetching stats:", error);
      setStats((prev) => ({ ...prev, loading: false }));
    }
  }, []);

  useEffect(() => {
    fetchSkills();
    fetchFeaturedTeachers();
    fetchStats();
  }, [fetchSkills, fetchFeaturedTeachers, fetchStats]);

  // Close profile menu on outside click or Escape
  useEffect(() => {
    const handleClickOutside = (event) => {
      if (showProfileMenu && event.target && !event.target.closest(".profile-dropdown")) {
        setShowProfileMenu(false);
      }
    };
    const handleKeyDown = (event) => {
      if (event.key === "Escape" && showProfileMenu) {
        setShowProfileMenu(false);
      }
    };

    document.addEventListener("mousedown", handleClickOutside);
    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("mousedown", handleClickOutside);
      document.removeEventListener("keydown", handleKeyDown);
    };
  }, [showProfileMenu]);

  const categories = useMemo(() => {
    return Array.from(new Set(skills.map((s) => s.category).filter(Boolean)));
  }, [skills]);

  const filteredSkills = useMemo(() => {
    const q = debouncedSearch.toLowerCase();
    return skills.filter((skill) => {
      const matchesSearch =
        !q ||
        (skill.name && skill.name.toLowerCase().includes(q)) ||
        (skill.description && skill.description.toLowerCase().includes(q));
      const matchesCategory = !selectedCategory || skill.category === selectedCategory;
      return matchesSearch && matchesCategory;
    });
  }, [skills, debouncedSearch, selectedCategory]);

  return (
    <div className="min-h-screen bg-gradient-to-br from-blue-50 via-white to-purple-50">
      {/* Header */}
      <header className="bg-white shadow-sm border-b">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-4">
          <div className="flex items-center justify-between">
            <div className="flex items-center space-x-3">
              <div className="w-10 h-10 bg-gradient-to-r from-blue-600 to-purple-600 rounded-lg flex items-center justify-center">
                <Sparkles className="w-6 h-6 text-white" />
              </div>
              <div>
                <h1 className="text-2xl font-bold text-gray-900">SkillSwap</h1>
                <p className="text-sm text-gray-600">Learn Anything, Teach Everything</p>
              </div>
            </div>
            <div className="flex items-center space-x-4">
              <Link href="/skills" className="px-4 py-2 text-gray-700 hover:text-gray-900 font-medium">
                Browse Skills
              </Link>

              {/* Profile Dropdown or Auth Buttons */}
              {!userLoading && user ? (
                <div className="relative profile-dropdown">
                  <button
                    onClick={() => setShowProfileMenu((s) => !s)}
                    aria-haspopup="menu"
                    aria-expanded={showProfileMenu}
                    className="flex items-center space-x-2 px-3 py-2 text-gray-700 hover:text-gray-900 focus:outline-none"
                  >
                    <div className="w-8 h-8 bg-gradient-to-r from-blue-500 to-purple-500 rounded-full flex items-center justify-center text-white font-bold text-sm">
                      {user.name?.charAt(0) || user.email?.charAt(0) || "U"}
                    </div>
                    <span className="hidden md:block font-medium">{user.name || "Profile"}</span>
                    <ChevronDown className="w-4 h-4" />
                  </button>

                  {showProfileMenu && (
                    <div className="absolute right-0 mt-2 w-48 bg-white rounded-md shadow-lg ring-1 ring-black ring-opacity-5 z-50">
                      <div className="py-1">
                        <div className="px-4 py-2 border-b border-gray-100">
                          <p className="text-sm font-medium text-gray-900">{user.name}</p>
                          <p className="text-sm text-gray-500">{user.email}</p>
                        </div>
                        <Link href="/profile" className="flex items-center px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">
                          <User className="w-4 h-4 mr-3" />
                          View Profile
                        </Link>
                        <Link href="/dashboard" className="flex items-center px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">
                          <BookOpen className="w-4 h-4 mr-3" />
                          Dashboard
                        </Link>
                        <a href="/account/logout" className="flex items-center px-4 py-2 text-sm text-gray-700 hover:bg-gray-100">
                          <LogOut className="w-4 h-4 mr-3" />
                          Sign Out
                        </a>
                      </div>
                    </div>
                  )}
                </div>
              ) : (
                <>
                  <Link href="/account/signin" className="px-4 py-2 text-gray-700 hover:text-gray-900 font-medium">
                    Sign In
                  </Link>
                  <Link href="/account/signup" className="px-6 py-2 bg-blue-600 text-white rounded-lg hover:bg-blue-700 font-medium">
                    Get Started
                  </Link>
                </>
              )}
            </div>
          </div>
        </div>
      </header>

      {/* Hero Section */}
      <section className="py-20 px-4 sm:px-6 lg:px-8">
        <div className="max-w-4xl mx-auto text-center">
          <h2 className="text-5xl font-bold text-gray-900 mb-6">
            Connect. Learn. <span className="text-blue-600">Grow.</span>
          </h2>
          <p className="text-xl text-gray-600 mb-8 max-w-2xl mx-auto">
            Join a community where everyone is both a teacher and a student.
            Share your skills, learn from others, and grow together through
            peer-to-peer education.
          </p>

          {/* Search Bar */}
          <div className="max-w-2xl mx-auto mb-12">
            <div className="relative">
              <Search className="absolute left-4 top-1/2 transform -translate-y-1/2 text-gray-400 w-5 h-5" />
              <input
                type="search"
                aria-label="Search skills"
                placeholder="What would you like to learn today?"
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="w-full pl-12 pr-4 py-4 text-lg border border-gray-300 rounded-xl focus:ring-2 focus:ring-blue-500 focus:border-transparent"
              />
            </div>
          </div>

          {/* Stats */}
          <div className="grid grid-cols-1 md:grid-cols-3 gap-8 mb-16">
            <div className="text-center">
              <div className="w-16 h-16 bg-blue-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <Users className="w-8 h-8 text-blue-600" />
              </div>
              <h3 className="text-2xl font-bold text-gray-900">
                {stats.loading ? <div className="animate-pulse bg-gray-200 h-8 w-16 mx-auto rounded"></div> : stats.activeLearnersDisplay}
              </h3>
              <p className="text-gray-600">Active Learners</p>
            </div>
            <div className="text-center">
              <div className="w-16 h-16 bg-purple-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <BookOpen className="w-8 h-8 text-purple-600" />
              </div>
              <h3 className="text-2xl font-bold text-gray-900">
                {stats.loading ? <div className="animate-pulse bg-gray-200 h-8 w-16 mx-auto rounded"></div> : stats.skillsCount}
              </h3>
              <p className="text-gray-600">Skills Available</p>
            </div>
            <div className="text-center">
              <div className="w-16 h-16 bg-green-100 rounded-full flex items-center justify-center mx-auto mb-4">
                <Star className="w-8 h-8 text-green-600" />
              </div>
              <h3 className="text-2xl font-bold text-gray-900">
                {stats.loading ? <div className="animate-pulse bg-gray-200 h-8 w-16 mx-auto rounded"></div> : stats.averageRatingDisplay}
              </h3>
              <p className="text-gray-600">Average Rating</p>
            </div>
          </div>
        </div>
      </section>

      {/* Categories */}
      <section className="py-16 px-4 sm:px-6 lg:px-8 bg-white">
        <div className="max-w-7xl mx-auto">
          <h3 className="text-3xl font-bold text-gray-900 text-center mb-12">
            Explore Skills by Category
          </h3>

          <div className="flex flex-wrap justify-center gap-4 mb-8">
            <button
              onClick={() => setSelectedCategory("")}
              aria-pressed={!selectedCategory}
              className={`px-6 py-3 rounded-full font-medium transition-colors ${!selectedCategory ? "bg-blue-600 text-white" : "bg-gray-100 text-gray-700 hover:bg-gray-200"}`}
            >
              All Categories
            </button>
            {categories.map((category) => (
              <button
                key={category}
                onClick={() => setSelectedCategory(category)}
                aria-pressed={selectedCategory === category}
                className={`px-6 py-3 rounded-full font-medium transition-colors ${selectedCategory === category ? "bg-blue-600 text-white" : "bg-gray-100 text-gray-700 hover:bg-gray-200"}`}
              >
                {category}
              </button>
            ))}
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
            {filteredSkills.slice(0, 9).map((skill) => (
              <div key={skill.id} className="bg-white border border-gray-200 rounded-xl p-6 hover:shadow-lg transition-shadow">
                <div className="flex items-start justify-between mb-4">
                  <div>
                    <h4 className="text-lg font-semibold text-gray-900 mb-2">{skill.name}</h4>
                    <span className="inline-block px-3 py-1 bg-blue-100 text-blue-800 text-sm rounded-full">{skill.category ?? "General"}</span>
                  </div>
                </div>
                <p className="text-gray-600 mb-4">{skill.description}</p>
                <Link href="/skills" className="flex items-center text-blue-600 hover:text-blue-700 font-medium">Find Teachers<ArrowRight className="w-4 h-4 ml-1" /></Link>
              </div>
            ))}
          </div>
        </div>
      </section>

      {/* Featured Teachers */}
      <section className="py-16 px-4 sm:px-6 lg:px-8 bg-gray-50">
        <div className="max-w-7xl mx-auto">
          <h3 className="text-3xl font-bold text-gray-900 text-center mb-12">Sample Teacher Profiles</h3>

          {featuredTeachers.length > 0 ? (
            <>
              <div className="text-center mb-8"><p className="text-amber-600 bg-amber-50 border border-amber-200 rounded-lg px-4 py-2 inline-block">📚 These are demo profiles to show how the platform works</p></div>

              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
                {featuredTeachers.slice(0, 6).map((teacher) => (
                  <div key={teacher.id} className="bg-white rounded-xl p-6 shadow-sm hover:shadow-md transition-shadow relative">
                    {/* Demo Badge */}
                    <div className="absolute top-4 right-4 bg-amber-100 text-amber-800 text-xs font-medium px-2 py-1 rounded-full">DEMO</div>

                    <div className="flex items-center mb-4">
                      <div className="w-12 h-12 bg-gradient-to-r from-blue-500 to-purple-500 rounded-full flex items-center justify-center text-white font-bold text-lg">{teacher.full_name?.charAt(0) || "U"}</div>
                      <div className="ml-4">
                        <h4 className="font-semibold text-gray-900">{teacher.full_name} <span className="text-gray-400 text-sm">(Sample)</span></h4>
                        <p className="text-sm text-gray-600">{teacher.location || "Location not specified"}</p>
                      </div>
                    </div>

                    <div className="mb-4">
                      <h5 className="font-medium text-gray-900 mb-1">{teacher.skill_name}</h5>
                      <div className="flex items-center justify-between">
                        <span className="text-sm text-gray-600 capitalize">{teacher.proficiency_level ?? "Intermediate"} level</span>
                        {teacher.hourly_rate ? (
                          <span className="text-sm font-medium text-green-600">${teacher.hourly_rate}/hr</span>
                        ) : teacher.available_for_barter ? (
                          <span className="text-sm font-medium text-blue-600">Barter Available</span>
                        ) : null}
                      </div>
                    </div>

                    <p className="text-gray-600 text-sm mb-4 line-clamp-2">{teacher.description || teacher.bio || "Passionate about sharing knowledge and helping others learn."}</p>

                    <button className="w-full py-2 bg-gray-300 text-gray-600 rounded-lg cursor-not-allowed font-medium" disabled>Sample Profile - Sign Up to Connect</button>
                  </div>
                ))}
              </div>
            </>
          ) : (
            <div className="text-center py-12">
              <div className="w-20 h-20 bg-gray-100 rounded-full flex items-center justify-center mx-auto mb-6"><Users className="w-10 h-10 text-gray-400" /></div>
              <h4 className="text-xl font-semibold text-gray-900 mb-2">Ready for Real Teachers</h4>
              <p className="text-gray-600 mb-6 max-w-md mx-auto">Be among the first to join our community! Sign up and start sharing your skills with others.</p>
              <Link href="/account/signup" className="inline-flex items-center px-6 py-3 bg-blue-600 text-white rounded-lg hover:bg-blue-700 font-medium"><Users className="w-5 h-5 mr-2" />Become a Teacher</Link>
            </div>
          )}
        </div>
      </section>

      {/* CTA Section */}
      <section className="py-20 px-4 sm:px-6 lg:px-8 bg-gradient-to-r from-blue-600 to-purple-600">
        <div className="max-w-4xl mx-auto text-center">
          <h3 className="text-4xl font-bold text-white mb-6">Ready to Start Your Learning Journey?</h3>
          <p className="text-xl text-blue-100 mb-8">Join thousands of learners and teachers in our community. Share what you know, learn what you love.</p>
          <div className="flex flex-col sm:flex-row gap-4 justify-center">
            <Link href="/account/signup" className="px-8 py-4 bg-white text-blue-600 rounded-lg hover:bg-gray-50 font-semibold text-lg">Start Learning</Link>
            <Link href="/account/signup" className="px-8 py-4 border-2 border-white text-white rounded-lg hover:bg-white hover:text-blue-600 font-semibold text-lg">Become a Teacher</Link>
          </div>
        </div>
      </section>

      {/* Footer */}
      <footer className="bg-gray-900 text-white py-12 px-4 sm:px-6 lg:px-8">
        <div className="max-w-7xl mx-auto">
          <div className="grid grid-cols-1 md:grid-cols-4 gap-8">
            <div>
              <div className="flex items-center space-x-2 mb-4"><Sparkles className="w-6 h-6" /><span className="text-xl font-bold">SkillSwap</span></div>
              <p className="text-gray-400">Connecting learners and teachers worldwide through peer-to-peer education.</p>
            </div>
            <div>
              <h4 className="font-semibold mb-4">Platform</h4>
              <ul className="space-y-2 text-gray-400"><li><Link href="/skills" className="hover:text-white">Browse Skills</Link></li><li><Link href="/account/signup" className="hover:text-white">Join Community</Link></li><li><Link href="/dashboard" className="hover:text-white">Dashboard</Link></li></ul>
            </div>
            <div>
              <h4 className="font-semibold mb-4">Community</h4>
              <ul className="space-y-2 text-gray-400"><li><Link href="/account/signup" className="hover:text-white">Get Started</Link></li><li><Link href="/skills" className="hover:text-white">Find Teachers</Link></li><li><Link href="/account/signup" className="hover:text-white">Become Teacher</Link></li></ul>
            </div>
            <div>
              <h4 className="font-semibold mb-4">Support</h4>
              <ul className="space-y-2 text-gray-400"><li><Link href="/dashboard" className="hover:text-white">Help Center</Link></li><li><Link href="/profile" className="hover:text-white">My Profile</Link></li><li><Link href="/account/signin" className="hover:text-white">Sign In</Link></li></ul>
            </div>
          </div>
          <div className="border-t border-gray-800 mt-8 pt-8 text-center text-gray-400"><p>&copy; 2025 SkillSwap. All rights reserved.</p></div>
        </div>
      </footer>
    </div>
  );
}
EOF

# pages/index.jsx compatibility
cat > pages/index.jsx <<'EOF'
export { default } from "../app/page";
EOF

# components/HomePage.jsx compatibility
cat > components/HomePage.jsx <<'EOF'
export { default } from "../app/page";
EOF

# API stubs
cat > pages/api/skills.js <<'EOF'
export default function handler(req, res) {
  res.status(200).json([
    { id: 1, name: "Guitar", description: "Learn guitar basics", category: "Music" },
    { id: 2, name: "JavaScript", description: "Learn JS fundamentals", category: "Programming" }
  ]);
}
EOF

mkdir -p pages/api/user-skills
cat > pages/api/user-skills/teaching.js <<'EOF'
export default function handler(req, res) {
  res.status(200).json([
    {
      id: 1,
      full_name: "Alice Demo",
      location: "Sample City",
      skill_name: "Guitar",
      proficiency_level: "Beginner",
      hourly_rate: 20,
      available_for_barter: false,
      description: "I can teach basic chords and strumming."
    },
    {
      id: 2,
      full_name: "Bob Demo",
      location: "Sample Town",
      skill_name: "JavaScript",
      proficiency_level: "Intermediate",
      hourly_rate: 30,
      available_for_barter: true,
      description: "I teach JavaScript fundamentals and project work."
    }
  ]);
}
EOF

cat > pages/api/stats.js <<'EOF'
export default function handler(req, res) {
  res.status(200).json({
    activeLearnersDisplay: "1.2k",
    averageRatingDisplay: "4.8",
    skillsCount: 42
  });
}
EOF

# useUser stub
mkdir -p src/utils
cat > src/utils/useUser.js <<'EOF'
import { useEffect, useState } from "react";

export default function useUser() {
  const [state, setState] = useState({ data: null, loading: true });
  useEffect(() => {
    // For local testing, you can uncomment to simulate a logged-in user:
    // setState({ data: { name: "Demo User", email: "demo@example.com" }, loading: false });
    setState({ data: null, loading: false });
  }, []);
  return state;
}
EOF

# README if missing
if [ ! -f README.md ]; then
  cat > README.md <<'EOF'
# SkillSwap
Demo homepage + API stubs
EOF
fi

git add .
git commit -m "Refactor: update homepage to improved JS version (debounced search, accessibility, performance)" || true

echo "Attempting to push to origin/main (this may require proper permissions)..."
git push -u origin main || {
  echo "Push failed. If you see permission or remote state errors, ensure your SSH key is added to GitHub or use HTTPS with a PAT."
  exit 1
}

echo "Done. If the push succeeded, visit https://github.com/Teezuss/SkillSwap to confirm."
