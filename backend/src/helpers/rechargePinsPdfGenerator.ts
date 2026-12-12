/**
 * Recharge Pins PDF Generator
 * 
 * Generates professional, branded PDF documents for recharge card PINs
 * Each card includes:
 * - ZealChat branding
 * - Card denomination
 * - Serial number
 * - PIN number
 * - Usage instructions
 * - Network provider
 */

import * as admin from 'firebase-admin';
import PDFDocument from 'pdfkit';

interface EPinData {
  amount: string;
  pin: string;
  serial: string;
  instruction: string;
}

interface GeneratePDFOptions {
  epins: EPinData[];
  network: string;
  transactionId: string;
  userId: string;
  quantity: number;
  generatedAt: Date;
}

/**
 * Generate PDF for recharge cards
 * Returns Firebase Storage URL
 */
export async function generateRechargePinsPDF(
  options: GeneratePDFOptions
): Promise<string> {
  const {
    epins,
    network,
    transactionId,
    userId,
    quantity,
    generatedAt,
  } = options;

  console.log(`📄 Generating PDF for ${quantity} recharge cards...`);

  // Create PDF document (A4 size)
  const doc = new PDFDocument({
    size: 'A4',
    margin: 30,
    info: {
      Title: `ZealChat Recharge Cards - ${network.toUpperCase()}`,
      Author: 'ZealChat',
      Subject: `${quantity}x ${epins[0]?.amount || ''} ${network.toUpperCase()} Recharge Cards`,
      Creator: 'ZealChat Recharge Card Generator',
    },
  });

  // Create buffer to store PDF
  const chunks: Buffer[] = [];
  doc.on('data', (chunk) => chunks.push(chunk));

  // Build PDF content
  await buildPDFContent(doc, options);

  // Finalize PDF
  doc.end();

  // Wait for PDF to finish
  await new Promise<void>((resolve) => {
    doc.on('end', () => resolve());
  });

  // Combine chunks into single buffer
  const pdfBuffer = Buffer.concat(chunks);

  // Upload to Firebase Storage
  const fileName = `recharge_pins/${userId}/${transactionId}.pdf`;
  const bucket = admin.storage().bucket();
  const file = bucket.file(fileName);

  await file.save(pdfBuffer, {
    contentType: 'application/pdf',
    metadata: {
      metadata: {
        firebaseStorageDownloadTokens: transactionId,
        userId,
        network,
        quantity: quantity.toString(),
        generatedAt: generatedAt.toISOString(),
      },
    },
  });

  // Make file publicly accessible
  await file.makePublic();

  const publicUrl = `https://storage.googleapis.com/${bucket.name}/${fileName}`;
  
  console.log(`✅ PDF uploaded to: ${publicUrl}`);
  
  return publicUrl;
}

/**
 * Build PDF content with branded recharge cards
 */
async function buildPDFContent(
  doc: PDFKit.PDFDocument,
  options: GeneratePDFOptions
): Promise<void> {
  const { epins, network, transactionId, quantity, generatedAt } = options;

  // Colors
  const primaryColor = '#6366F1'; // Indigo
  const secondaryColor = '#10B981'; // Green
  const textColor = '#1F2937';
  const lightGray = '#F3F4F6';

  // Page 1: Cover Page
  drawCoverPage(doc, network, quantity, epins[0]?.amount || '', generatedAt, primaryColor, secondaryColor, textColor, lightGray);

  // Add recharge cards (2 per page for better print quality)
  for (let i = 0; i < epins.length; i++) {
    // Add new page after cover, and for every 2 cards
    if (i > 0 && i % 2 === 0) {
      doc.addPage();
    }

    const yPosition = i % 2 === 0 ? 60 : 450;
    
    drawRechargeCard(
      doc,
      epins[i],
      network,
      yPosition,
      i + 1,
      primaryColor,
      secondaryColor,
      textColor,
      lightGray
    );
  }

  // Last page: Usage instructions & support
  doc.addPage();
  drawInstructionsPage(doc, network, transactionId, primaryColor, textColor);
}

/**
 * Draw cover page
 */
function drawCoverPage(
  doc: PDFKit.PDFDocument,
  network: string,
  quantity: number,
  amount: string,
  generatedAt: Date,
  primaryColor: string,
  secondaryColor: string,
  textColor: string,
  lightGray: string
): void {
  const pageWidth = doc.page.width;
  const pageHeight = doc.page.height;

  // Background gradient effect (using rectangles)
  doc.rect(0, 0, pageWidth, pageHeight).fill('#FAFAFA');
  
  // Top accent bar
  doc.rect(0, 0, pageWidth, 100).fill(primaryColor);

  // ZealChat Logo/Brand (text-based)
  doc.fontSize(48)
    .fillColor('#FFFFFF')
    .font('Helvetica-Bold')
    .text('ZealChat', 50, 30, { align: 'left' });

  // Subtitle
  doc.fontSize(14)
    .fillColor('#E5E7EB')
    .font('Helvetica')
    .text('Recharge Card Portal', 50, 85);

  // Main content
  doc.moveDown(4);

  // Title
  doc.fontSize(36)
    .fillColor(primaryColor)
    .font('Helvetica-Bold')
    .text('Recharge Cards', { align: 'center' });

  doc.moveDown(1);

  // Network badge
  doc.fontSize(24)
    .fillColor(textColor)
    .font('Helvetica')
    .text(network.toUpperCase(), { align: 'center' });

  doc.moveDown(2);

  // Card details in box
  const boxY = doc.y;
  const boxHeight = 150;
  
  doc.roundedRect(100, boxY, pageWidth - 200, boxHeight, 10)
    .fill(lightGray);

  // Details
  doc.fontSize(18)
    .fillColor(textColor)
    .font('Helvetica-Bold')
    .text(`${quantity} Cards`, 0, boxY + 30, { align: 'center', width: pageWidth });

  doc.fontSize(32)
    .fillColor(secondaryColor)
    .font('Helvetica-Bold')
    .text(`₦${amount} each`, 0, boxY + 65, { align: 'center', width: pageWidth });

  doc.fontSize(14)
    .fillColor('#6B7280')
    .font('Helvetica')
    .text(`Total Value: ₦${parseInt(amount) * quantity}`, 0, boxY + 110, { align: 'center', width: pageWidth });

  // Generated timestamp
  doc.fontSize(12)
    .fillColor('#9CA3AF')
    .font('Helvetica')
    .text(
      `Generated: ${generatedAt.toLocaleDateString('en-NG', {
        year: 'numeric',
        month: 'long',
        day: 'numeric',
        hour: '2-digit',
        minute: '2-digit',
      })}`,
      0,
      pageHeight - 100,
      { align: 'center', width: pageWidth }
    );

  // Footer
  doc.fontSize(10)
    .fillColor('#D1D5DB')
    .text('Powered by ZealChat • www.zealchat.com', 0, pageHeight - 50, {
      align: 'center',
      width: pageWidth,
    });
}

/**
 * Draw individual recharge card
 */
function drawRechargeCard(
  doc: PDFKit.PDFDocument,
  epin: EPinData,
  network: string,
  yPosition: number,
  cardNumber: number,
  primaryColor: string,
  secondaryColor: string,
  textColor: string,
  lightGray: string
): void {
  const pageWidth = doc.page.width;
  const cardWidth = pageWidth - 100;
  const cardHeight = 340;
  const cardX = 50;

  // Card border with shadow effect
  doc.rect(cardX + 3, yPosition + 3, cardWidth, cardHeight)
    .fill('#E5E7EB');
  
  // Main card
  doc.roundedRect(cardX, yPosition, cardWidth, cardHeight, 12)
    .fill('#FFFFFF')
    .stroke('#E5E7EB');

  // Header section with gradient (simulated with colors)
  doc.roundedRect(cardX, yPosition, cardWidth, 80, 12)
    .fill(primaryColor);

  // Card number badge
  doc.circle(cardX + cardWidth - 35, yPosition + 25, 20)
    .fill('#FFFFFF')
    .fillColor(primaryColor)
    .fontSize(14)
    .font('Helvetica-Bold')
    .text(`#${cardNumber}`, cardX + cardWidth - 48, yPosition + 17, { width: 30, align: 'center' });

  // ZealChat branding
  doc.fontSize(24)
    .fillColor('#FFFFFF')
    .font('Helvetica-Bold')
    .text('ZealChat', cardX + 20, yPosition + 20);

  // Network
  doc.fontSize(12)
    .fillColor('#E5E7EB')
    .font('Helvetica')
    .text(`${network.toUpperCase()} Recharge Card`, cardX + 20, yPosition + 52);

  // Amount badge
  const amountY = yPosition + 100;
  doc.roundedRect(cardX + 20, amountY, 150, 60, 8)
    .fill(lightGray);

  doc.fontSize(12)
    .fillColor('#6B7280')
    .font('Helvetica')
    .text('Denomination', cardX + 30, amountY + 12);

  doc.fontSize(28)
    .fillColor(secondaryColor)
    .font('Helvetica-Bold')
    .text(`₦${epin.amount}`, cardX + 30, amountY + 28);

  // Serial number section
  const serialY = amountY + 80;
  doc.fontSize(10)
    .fillColor('#6B7280')
    .font('Helvetica')
    .text('SERIAL NUMBER', cardX + 20, serialY);

  doc.roundedRect(cardX + 20, serialY + 18, cardWidth - 40, 35, 6)
    .fill(lightGray);

  doc.fontSize(14)
    .fillColor(textColor)
    .font('Courier-Bold')
    .text(epin.serial, cardX + 30, serialY + 27);

  // PIN section (highlighted)
  const pinY = serialY + 70;
  doc.fontSize(10)
    .fillColor('#6B7280')
    .font('Helvetica')
    .text('RECHARGE PIN', cardX + 20, pinY);

  doc.roundedRect(cardX + 20, pinY + 18, cardWidth - 40, 45, 6)
    .fill('#FEF3C7')
    .stroke('#F59E0B');

  doc.fontSize(20)
    .fillColor('#92400E')
    .font('Courier-Bold')
    .text(epin.pin, cardX + 30, pinY + 30);

  // Usage instruction at bottom
  doc.fontSize(9)
    .fillColor('#6B7280')
    .font('Helvetica-Oblique')
    .text(epin.instruction, cardX + 20, yPosition + cardHeight - 35, {
      width: cardWidth - 40,
      align: 'left',
    });

  // Divider line above instruction
  doc.moveTo(cardX + 20, yPosition + cardHeight - 45)
    .lineTo(cardX + cardWidth - 20, yPosition + cardHeight - 45)
    .stroke('#E5E7EB');
}

/**
 * Draw instructions page
 */
function drawInstructionsPage(
  doc: PDFKit.PDFDocument,
  network: string,
  transactionId: string,
  primaryColor: string,
  textColor: string
): void {
  const pageWidth = doc.page.width;

  // Header
  doc.fontSize(28)
    .fillColor(primaryColor)
    .font('Helvetica-Bold')
    .text('How to Use Your Recharge Cards', 50, 60);

  doc.moveDown(2);

  // Instructions
  const instructions = [
    {
      title: 'Recharge Method',
      text: `Dial the USSD code shown on each card for ${network.toUpperCase()}.`,
    },
    {
      title: 'Scratch Card Alternative',
      text: 'You can also share these PINs with customers as virtual recharge cards.',
    },
    {
      title: 'Multiple Uses',
      text: 'Each PIN can only be used once. Keep them secure until needed.',
    },
    {
      title: 'Validity',
      text: 'These PINs do not expire. Use them anytime.',
    },
  ];

  let yPos = doc.y;

  instructions.forEach((item, index) => {
    // Number badge
    doc.circle(60, yPos + 10, 15)
      .fill(primaryColor);

    doc.fontSize(12)
      .fillColor('#FFFFFF')
      .font('Helvetica-Bold')
      .text(`${index + 1}`, 54, yPos + 5);

    // Title
    doc.fontSize(16)
      .fillColor(textColor)
      .font('Helvetica-Bold')
      .text(item.title, 90, yPos);

    // Description
    doc.fontSize(12)
      .fillColor('#6B7280')
      .font('Helvetica')
      .text(item.text, 90, yPos + 22, { width: pageWidth - 140 });

    yPos += 85;
  });

  // Important notice
  doc.moveDown(3);
  const noticeY = doc.y;

  doc.roundedRect(50, noticeY, pageWidth - 100, 100, 8)
    .fill('#FEF3C7')
    .stroke('#F59E0B');

  doc.fontSize(14)
    .fillColor('#92400E')
    .font('Helvetica-Bold')
    .text('⚠️ Important', 70, noticeY + 20);

  doc.fontSize(11)
    .fillColor('#78350F')
    .font('Helvetica')
    .text(
      'Keep these PINs confidential. Anyone with access to the PIN can use it to recharge. ZealChat is not responsible for unauthorized use of shared PINs.',
      70,
      noticeY + 45,
      { width: pageWidth - 140 }
    );

  // Support section
  doc.fontSize(12)
    .fillColor('#6B7280')
    .font('Helvetica')
    .text(
      'Need help? Contact ZealChat support',
      0,
      doc.page.height - 100,
      { align: 'center', width: pageWidth }
    );

  // Transaction reference
  doc.fontSize(10)
    .fillColor('#9CA3AF')
    .font('Courier')
    .text(
      `Transaction ID: ${transactionId}`,
      0,
      doc.page.height - 70,
      { align: 'center', width: pageWidth }
    );

  // Footer
  doc.fontSize(10)
    .fillColor('#D1D5DB')
    .font('Helvetica')
    .text('© 2024 ZealChat. All rights reserved.', 0, doc.page.height - 40, {
      align: 'center',
      width: pageWidth,
    });
}
