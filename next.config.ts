import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  output: "standalone",
  allowedDevOrigins: ["https://*.space-z.ai"],
  // TypeScript errors are NEVER ignored — build fails on type errors.
  typescript: {
    ignoreBuildErrors: false,
  },
  reactStrictMode: true,
  images: {
    remotePatterns: [],
    // Serve modern formats with sensible quality for photo-real art
    formats: ["image/avif", "image/webp"],
    minimumCacheTTL: 2678400, // 31 days
    deviceSizes: [360, 390, 480, 640, 768, 1024, 1280, 1440, 1920],
  },
};

export default nextConfig;
