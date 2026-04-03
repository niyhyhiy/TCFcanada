import type { Metadata } from 'next';
import type { ReactNode } from 'react';
import './globals.css';

export const metadata: Metadata = {
  title: 'TCF Canada Prototype',
  description: 'Dark mode prototype for TCF preparation',
};

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en">
      <body className="bg-ink text-zinc-100 antialiased">{children}</body>
    </html>
  );
}
