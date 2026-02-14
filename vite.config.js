import {defineConfig} from 'vite';
import laravel from 'laravel-vite-plugin';
import path from 'path';
import fg from 'fast-glob';

let importedAllow;
let importedAliasMap;
try {
    const mod = await import('./vite-package.js');
    importedAllow = mod.allowPaths ?? mod.default?.allowPaths ?? [];
    importedAliasMap = mod.packageAlias ?? mod.default?.packageAlias ?? {};
} catch (error) {
    console.warn('vite.config.js: using fallback allow list for composer assets', error?.message ?? error);
    importedAllow = [];
    importedAliasMap = {};
}

const allow = Array.isArray(importedAllow) ? importedAllow.filter(Boolean) : [importedAllow].filter(Boolean);
const aliasMap = importedAliasMap ?? {};

const resolveToProjectRoot = (targetPath) => {
    if (!targetPath) {
        return null;
    }
    const trimmed = targetPath.trim();
    if (!trimmed) {
        return null;
    }
    if (/^[a-zA-Z]:[\\/]/.test(trimmed) || trimmed.startsWith('\\\\')) {
        return path.normalize(trimmed);
    }
    if (trimmed.startsWith('/')) {
        const normalizedDir = __dirname.replace(/\\/g, '/');
        const normalizedTarget = trimmed.replace(/\\/g, '/');
        if (normalizedTarget.startsWith(normalizedDir)) {
            return trimmed;
        }
        return path.resolve(__dirname, trimmed.replace(/^\/+/, ''));
    }
    return path.resolve(__dirname, trimmed);
};

const baseAllowPaths = [
    'vendor/uxmaltech/backoffice-ui/resources/js/boui/',
    'vendor/uxmaltech/backoffice-ui/resources/css/',
    'resources/css/',
    'resources/js/',
    'resources/scss/',
].map(resolveToProjectRoot);

const resolvedAllowPaths = allow
    .map((entry) => resolveToProjectRoot(entry))
    .filter(Boolean);

const viteAllow = [
    ...baseAllowPaths.filter(Boolean),
    ...resolvedAllowPaths,
];

const normalizedAllowForWatch = viteAllow.map((entry) => entry.replace(/\\/g, '/'));


const inputs = fg.sync([
    'resources/js/**/*.js',
    'resources/css/**/*.css',
    'resources/scss/**/*.scss',
]);

export default defineConfig({
    plugins: [
        laravel({
            input: inputs,
            refresh: [
                'app/Domains/**/*.php',
                'app/Http/Controllers/**/*.php',
            ],
        }),
    ],
    resolve: {
        alias: {
            '@backoffice-ui': path.resolve(__dirname, 'vendor/uxmaltech/backoffice-ui/resources/js/boui/'),
            '@uxmal-app': path.resolve(__dirname, 'resources/'),
            resources: path.resolve(__dirname, 'resources/'),
            ...Object.fromEntries(
                Object.entries(aliasMap).map(([key, targetPath]) => [key, path.resolve(__dirname, targetPath)])
            ),
        },
    },
    server: {
        host: '0.0.0.0',
        port: 5173,
        strictPort: true,
        hmr: {
            host: '0.0.0.0',
            clientPort: 5173,
        },
        watch: {
            ignored: (p) => {
                const norm = p.replace(/\\/g, '/');
                if (normalizedAllowForWatch.some((allowedPath) => norm.includes(allowedPath))) {
                    // allowlist composer vendor js directory -> DO NOT ignore it
                    return false;
                }
                // ignore everything else under vendor and node_modules
                return norm.includes('/vendor/') || norm.includes('/node_modules/');
            }
        },
        fs: {
            // Permite servir archivos desde rutas adicionales dentro del contenedor
            allow: [
                ...viteAllow,
            ],
        },
    },
    emptyOutDir: true,
});
