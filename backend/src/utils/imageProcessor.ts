import sharp from 'sharp';
import fs from 'fs';
import path from 'path';

const isServerless = Boolean(process.env.VERCEL || process.env.AWS_LAMBDA_FUNCTION_NAME);

/**
 * Optimizes an uploaded image buffer into compressed WebP format.
 * On serverless platforms (Vercel) with read-only filesystems, returns a compact
 * WebP base64 data URL so requests never hang or fail with EROFS.
 */
export async function processAndSaveWebP(
  buffer: Buffer,
  subFolder: string = 'general',
  quality: number = 80
): Promise<{ relativePath: string; fullPath: string }> {
  // Resize overly large photos so receipts/avatars stay compact (~25-60KB)
  const webpBuffer = await sharp(buffer)
    .rotate()
    .resize({ width: 1200, height: 1200, fit: 'inside', withoutEnlargement: true })
    .webp({ quality, effort: 3 })
    .toBuffer();

  if (isServerless) {
    const dataUrl = `data:image/webp;base64,${webpBuffer.toString('base64')}`;
    return { relativePath: dataUrl, fullPath: '' };
  }

  try {
    const uploadsDir = path.join(process.cwd(), 'uploads', subFolder);
    if (!fs.existsSync(uploadsDir)) {
      fs.mkdirSync(uploadsDir, { recursive: true });
    }

    const fileName = `${Date.now()}-${Math.random().toString(36).substring(2, 9)}.webp`;
    const fullPath = path.join(uploadsDir, fileName);
    await fs.promises.writeFile(fullPath, webpBuffer);

    return { relativePath: `/uploads/${subFolder}/${fileName}`, fullPath };
  } catch (fsErr) {
    console.warn('[imageProcessor] Disk write failed, falling back to inline WebP data URL:', (fsErr as any)?.code || fsErr);
    const dataUrl = `data:image/webp;base64,${webpBuffer.toString('base64')}`;
    return { relativePath: dataUrl, fullPath: '' };
  }
}
