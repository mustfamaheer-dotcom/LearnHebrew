import React, { useEffect, useState, Suspense } from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { Navbar } from './components/common/Navbar';
import { ToastContainer } from './components/common/ToastContainer';
import { ConfirmDialogContainer } from './components/common/ConfirmDialogContainer';
import { ProtectedRoute } from './components/common/ProtectedRoute';
import { PageLoader } from './components/common/PageLoader';
import { ErrorBoundary } from './components/common/ErrorBoundary';
import { EnterpriseQuickAccessFloatingBar } from './components/common/EnterpriseQuickAccessFloatingBar';
import { useAuthStore } from './store/authStore';
import { useThemeStore } from './store/themeStore';

const ProfileSettingsModal = React.lazy(() =>
  import('./components/common/ProfileSettingsModal').then((m) => ({
    default: m.ProfileSettingsModal,
  }))
);
const CommandPaletteModal = React.lazy(() =>
  import('./components/common/CommandPaletteModal').then((m) => ({
    default: m.CommandPaletteModal,
  }))
);

// Lazy loaded routes with resilient named + default fallback
const resolveRoute = (m: any, name: string) => {
  const component = m.default || m[name];
  if (!component) {
    console.error(`[App] Failed to load route component "${name}". Available exports:`, Object.keys(m));
  }
  return { default: component };
};

const LandingPage = React.lazy(() =>
  import('./pages/LandingPage').then((m) => resolveRoute(m, 'LandingPage'))
);
const LoginPage = React.lazy(() =>
  import('./pages/LoginPage').then((m) => resolveRoute(m, 'LoginPage'))
);
const StudentDashboard = React.lazy(() =>
  import('./pages/student/StudentDashboard').then((m) => resolveRoute(m, 'StudentDashboard'))
);
const TeacherDashboard = React.lazy(() =>
  import('./pages/teacher/TeacherDashboard').then((m) => resolveRoute(m, 'TeacherDashboard'))
);
const AdminDashboard = React.lazy(() =>
  import('./pages/admin/AdminDashboard').then((m) => resolveRoute(m, 'AdminDashboard'))
);
const SalesDashboard = React.lazy(() =>
  import('./pages/sales/SalesDashboard').then((m) => resolveRoute(m, 'SalesDashboard'))
);
const CSDashboard = React.lazy(() =>
  import('./pages/cs/CSDashboard').then((m) => resolveRoute(m, 'CSDashboard'))
);
const ReviewRedirectPage = React.lazy(() =>
  import('./pages/shared/ReviewRedirectPage').then((m) => resolveRoute(m, 'ReviewRedirectPage'))
);
const PlacementTestPage = React.lazy(() =>
  import('./pages/placement-test/PlacementTestPage').then((m) => resolveRoute(m, 'PlacementTestPage'))
);
const LegalPage = React.lazy(() => import('./pages/LegalPage'));
const NotFoundPage = React.lazy(() => import('./pages/NotFoundPage'));

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      staleTime: 2 * 60 * 1000, // 2 minutes — instant cache hits on tab/page switches
      gcTime: 15 * 60 * 1000, // 15 minutes cache retention
      retry: 1,
      refetchOnWindowFocus: false,
      refetchOnReconnect: false,
    },
  },
});

export const App: React.FC = () => {
  const language = useAuthStore((state) => state.language);
  const isProfileModalOpen = useAuthStore((state) => state.isProfileModalOpen);
  const theme = useThemeStore((state) => state.theme);

  const isPlacementSubdomain =
    typeof window !== 'undefined' &&
    (window.location.hostname.startsWith('placementtest') ||
     window.location.hostname.includes('placementtest.engrew.com'));
  const [isCommandPaletteOpen, setIsCommandPaletteOpen] = useState(false);

  useEffect(() => {
    const isRtl = language === 'he' || language === 'ar';
    document.documentElement.dir = isRtl ? 'rtl' : 'ltr';
    document.documentElement.lang = language;

    // Localized document title & meta description per language
    const metaByLang: Record<string, { title: string; desc: string }> = {
      en: {
        title: 'Engrew · English & Hebrew 1-on-1 Live Lessons',
        desc: 'Learn English or Hebrew 1-on-1 with a dedicated teacher, a pre-built structured curriculum, and level exams. Pay per package with no monthly subscription.',
      },
      he: {
        title: 'Engrew · אנגלית ועברית, אחד על אחד',
        desc: 'מורה אחד לכל תלמיד, תוכנית לימודים בנויה מראש ומבחן בסוף כל שלב. משלמים לפי חבילת שיעורים, בלי חיוב חודשי ובלי הוראת קבע.',
      },
      ar: {
        title: 'Engrew · دروس فردية مباشرة في الإنجليزية والعبرية',
        desc: 'معلم واحد لكل طالب، منهج مبني مسبقاً واختبار في نهاية كل مرحلة. الدفع حسب الباقة بدون اشتراك شهري إلزامي.',
      },
    };
    const meta = metaByLang[language] || metaByLang.en;
    document.title = meta.title;

    const setMetaTag = (selector: string, attr: 'name' | 'property', key: string, content: string) => {
      let el = document.querySelector<HTMLMetaElement>(selector);
      if (!el) {
        el = document.createElement('meta');
        el.setAttribute(attr, key);
        document.head.appendChild(el);
      }
      el.setAttribute('content', content);
    };
    setMetaTag('meta[name="description"]', 'name', 'description', meta.desc);
    setMetaTag('meta[property="og:title"]', 'property', 'og:title', meta.title);
    setMetaTag('meta[property="og:description"]', 'property', 'og:description', meta.desc);
  }, [language]);

  useEffect(() => {
    if (theme === 'dark') {
      document.documentElement.classList.add('dark');
    } else {
      document.documentElement.classList.remove('dark');
    }
  }, [theme]);

  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        if (window.location.pathname === '/' || !useAuthStore.getState().user) {
          return;
        }
        e.preventDefault();
        setIsCommandPaletteOpen((prev) => !prev);
      }
    };
    const handleCustomOpen = () => {
      if (window.location.pathname === '/' || !useAuthStore.getState().user) return;
      setIsCommandPaletteOpen(true);
    };

    const handleAuxClick = (e: MouseEvent) => {
      if (e.button === 1) {
        // Mouse wheel middle-click: support opening in new tab smoothly
        const target = (e.target as HTMLElement)?.closest('a, [data-href]') as HTMLElement | null;
        if (target) {
          const href = target.getAttribute('href') || target.getAttribute('data-href');
          if (href && !href.startsWith('javascript:')) {
            window.open(href, '_blank', 'noopener,noreferrer');
          }
        }
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    window.addEventListener('auxclick', handleAuxClick);
    window.addEventListener('engrew:open-command-palette', handleCustomOpen);
    return () => {
      window.removeEventListener('keydown', handleKeyDown);
      window.removeEventListener('auxclick', handleAuxClick);
      window.removeEventListener('engrew:open-command-palette', handleCustomOpen);
    };
  }, []);

  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter future={{ v7_startTransition: true, v7_relativeSplatPath: true }}>
        <div className="min-h-screen w-full max-w-full overflow-x-clip bg-slate-50 dark:bg-slate-950 text-slate-900 dark:text-slate-100 flex flex-col font-sans transition-colors duration-200">
          <Navbar />
          <main className="flex-1 w-full max-w-full overflow-x-clip">
            <ErrorBoundary>
            <Suspense fallback={<PageLoader />}>
              <Routes>
                {/* Public Routes */}
                <Route path="/" element={isPlacementSubdomain ? <PlacementTestPage /> : <LandingPage />} />
                <Route path="/placement-test" element={<PlacementTestPage />} />
                <Route path="/legal" element={<LegalPage defaultSection="terms" />} />
                <Route path="/legal/:section" element={<LegalPage />} />
                <Route path="/terms" element={<LegalPage defaultSection="terms" />} />
                <Route path="/privacy" element={<LegalPage defaultSection="privacy" />} />
                <Route path="/refund-policy" element={<LegalPage defaultSection="refund" />} />
                <Route path="/cookies" element={<LegalPage defaultSection="cookies" />} />
                <Route path="/accessibility" element={<LegalPage defaultSection="accessibility" />} />
                <Route path="/login" element={<LoginPage />} />
                <Route path="/review/:token" element={<ReviewRedirectPage />} />

                {/* Student Routes */}
                <Route element={<ProtectedRoute allowedRoles={['STUDENT']} />}>
                  <Route path="/student" element={<StudentDashboard />} />
                  <Route path="/student/shorts" element={<StudentDashboard />} />
                  <Route path="/student/games" element={<StudentDashboard />} />
                  <Route path="/student/leaderboard" element={<StudentDashboard />} />
                </Route>

                {/* Teacher Routes */}
                <Route element={<ProtectedRoute allowedRoles={['TEACHER']} />}>
                  <Route path="/teacher" element={<TeacherDashboard />} />
                </Route>

                {/* Sales Routes */}
                <Route element={<ProtectedRoute allowedRoles={['SALES', 'ADMIN', 'SUPER_ADMIN']} />}>
                  <Route path="/sales" element={<SalesDashboard />} />
                </Route>

                {/* CS Routes */}
                <Route element={<ProtectedRoute allowedRoles={['CS', 'ADMIN', 'SUPER_ADMIN']} />}>
                  <Route path="/cs" element={<CSDashboard />} />
                </Route>

                {/* Admin Routes */}
                <Route element={<ProtectedRoute allowedRoles={['ADMIN', 'SUPER_ADMIN']} />}>
                  <Route path="/admin" element={<AdminDashboard />} />
                  <Route path="/admin/users" element={<AdminDashboard />} />
                  <Route path="/admin/packages" element={<AdminDashboard />} />
                  <Route path="/admin/free-trials" element={<AdminDashboard />} />
                </Route>

                {/* Catch all 404 */}
                <Route path="*" element={<NotFoundPage />} />
              </Routes>
            </Suspense>
            </ErrorBoundary>
          </main>
          <EnterpriseQuickAccessFloatingBar />
          {isCommandPaletteOpen && (
            <Suspense fallback={null}>
              <CommandPaletteModal
                isOpen={isCommandPaletteOpen}
                onClose={() => setIsCommandPaletteOpen(false)}
              />
            </Suspense>
          )}
          {isProfileModalOpen && (
            <Suspense fallback={null}>
              <ProfileSettingsModal />
            </Suspense>
          )}
          <ToastContainer />
          <ConfirmDialogContainer />
        </div>
      </BrowserRouter>
    </QueryClientProvider>
  );
};
export default App;
