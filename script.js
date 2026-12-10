const DELIVERY_FEE = 1000;
const FREE_DELIVERY_THRESHOLD = 5;
const WHATSAPP_NUMBER = "22676563585";
const WHATSAPP_NUMBER_2 = "22676260170";
const ORDER_EMAIL = "nikiemaelisee226@gmail.com";

const varietyButtons = document.querySelectorAll(".variety-btn");
const tierRows = document.querySelectorAll(".tier-row");
const selectedVarietyText = document.getElementById("selectedVarietyText");
const orderBreakdownText = document.getElementById("orderBreakdownText");
const totalQtyText = document.getElementById("totalQtyText");
const deliveryFeeText = document.getElementById("deliveryFeeText");
const totalPriceText = document.getElementById("totalPriceText");

let selectedVariety = "Poulet de Chair (vivant)";

const orderForm = document.getElementById("orderForm");
const whatsappBtn = document.getElementById("whatsappBtn");
const whatsappBtn2 = document.getElementById("whatsappBtn2");
const confirmModal = document.getElementById("confirmModal");
const modalMessage = document.getElementById("modalMessage");
const modalWhatsappLink = document.getElementById("modalWhatsappLink");
const modalWhatsappLink2 = document.getElementById("modalWhatsappLink2");
const closeModalBtn = document.getElementById("closeModalBtn");

document.getElementById("year").textContent = new Date().getFullYear();

function formatFCFA(amount) {
  return `${amount.toLocaleString("fr-FR")} FCFA`;
}

function parseTierQty(input) {
  const parsed = parseInt(input.value, 10);
  if (Number.isNaN(parsed) || parsed < 0) return 0;
  if (parsed > 100) return 100;
  return parsed;
}

function getOrderState() {
  const items = [];
  let totalQty = 0;
  let subtotal = 0;

  tierRows.forEach((row) => {
    const input = row.querySelector(".tier-qty");
    const qty = parseTierQty(input);
    input.value = qty;
    row.classList.toggle("has-qty", qty > 0);

    if (qty > 0) {
      const price = parseInt(row.dataset.price, 10);
      const label = row.dataset.label;
      items.push({ label, price, qty, lineTotal: qty * price });
      totalQty += qty;
      subtotal += qty * price;
    }
  });

  const delivery =
    totalQty === 0 ? 0 : totalQty >= FREE_DELIVERY_THRESHOLD ? 0 : DELIVERY_FEE;

  return {
    items,
    totalQty,
    subtotal,
    delivery,
    total: subtotal + delivery,
  };
}

function updateSummary() {
  const { items, totalQty, delivery, total } = getOrderState();

  if (items.length === 0) {
    orderBreakdownText.textContent = "Aucun poulet sélectionné";
  } else {
    orderBreakdownText.textContent = items
      .map((item) => `${item.qty} × ${formatFCFA(item.price)}`)
      .join(" + ");
  }

  totalQtyText.textContent =
    totalQty <= 1 ? `${totalQty} poulet` : `${totalQty} poulets`;

  if (totalQty === 0) {
    deliveryFeeText.textContent = "—";
  } else if (delivery === 0) {
    deliveryFeeText.textContent = "Gratuite (offre dès 5 poulets)";
  } else {
    deliveryFeeText.textContent = `${formatFCFA(delivery)} (Gratuite dès ${FREE_DELIVERY_THRESHOLD} poulets)`;
  }

  totalPriceText.textContent = formatFCFA(total);
}

function buildWhatsappUrl(targetNumber = WHATSAPP_NUMBER) {
  const { items, totalQty, delivery, total } = getOrderState();
  const name = document.getElementById("customerName").value.trim() || "Client";
  const phone = document.getElementById("customerPhone").value.trim() || "Non renseigné";
  const address = document.getElementById("customerAddress").value.trim() || "Non renseignée";
  const time = document.getElementById("deliveryTime").value;
  const note = document.getElementById("customerNote").value.trim();

  const itemLines = items.map(
    (item) =>
      `  • ${item.qty} × ${item.label} à ${formatFCFA(item.price)} = ${formatFCFA(item.lineTotal)}`
  );

  const lines = [
    `Bonjour WEND ZIIRI, je souhaite commander :`,
    `- Variété : ${selectedVariety}`,
    ...itemLines,
    `- Quantité totale : ${totalQty} poulet(s)`,
    `- Livraison : ${delivery === 0 ? "Gratuite" : formatFCFA(delivery)}`,
    `- Total : ${formatFCFA(total)}`,
    ``,
    `Nom : ${name}`,
    `Téléphone : ${phone}`,
    `Adresse : ${address}`,
    `Créneau : ${time}`,
  ];

  if (note) {
    lines.push(`Note : ${note}`);
  }

  return `https://wa.me/${targetNumber}?text=${encodeURIComponent(lines.join("\n"))}`;
}

function ensureAtLeastOneChicken() {
  const { totalQty } = getOrderState();
  if (totalQty === 0) {
    alert("Veuillez choisir au moins 1 poulet avant de commander.");
    return false;
  }
  return true;
}

varietyButtons.forEach((btn) => {
  btn.addEventListener("click", () => {
    selectedVariety = btn.dataset.variety;
    selectedVarietyText.textContent = selectedVariety;
    varietyButtons.forEach((b) => b.classList.toggle("active", b === btn));
  });
});

tierRows.forEach((row) => {
  const input = row.querySelector(".tier-qty");
  const minusBtn = row.querySelector(".tier-minus");
  const plusBtn = row.querySelector(".tier-plus");

  minusBtn.addEventListener("click", () => {
    input.value = Math.max(0, parseTierQty(input) - 1);
    updateSummary();
  });

  plusBtn.addEventListener("click", () => {
    input.value = Math.min(100, parseTierQty(input) + 1);
    updateSummary();
  });

  input.addEventListener("input", updateSummary);
});

orderForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  if (!ensureAtLeastOneChicken()) return;

  const { items, totalQty, delivery, total } = getOrderState();
  const name = document.getElementById("customerName").value.trim();
  const phone = document.getElementById("customerPhone").value.trim();
  const address = document.getElementById("customerAddress").value.trim();
  const time = document.getElementById("deliveryTime").value;
  const note = document.getElementById("customerNote").value.trim();

  const submitBtn = orderForm.querySelector('button[type="submit"]');
  const originalBtnText = submitBtn.textContent;
  submitBtn.disabled = true;
  submitBtn.textContent = "Envoi en cours...";

  const detail = items
    .map(
      (item) =>
        `${item.qty} x ${item.label} (${formatFCFA(item.price)}) = ${formatFCFA(item.lineTotal)}`
    )
    .join(" | ");

  let emailSent = false;
  try {
    const response = await fetch(`https://formsubmit.co/ajax/${ORDER_EMAIL}`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
        Accept: "application/json",
      },
      body: JSON.stringify({
        _subject: `Nouvelle commande WEND ZIIRI - ${name} (${totalQty} poulets)`,
        Variete: selectedVariety,
        Detail: detail,
        Quantite_Totale: `${totalQty} poulet(s)`,
        Livraison: delivery === 0 ? "Gratuite" : formatFCFA(delivery),
        Total_a_Payer: formatFCFA(total),
        Nom: name,
        Telephone: phone,
        Adresse: address,
        Creneau: time,
        Note: note || "Aucune",
      }),
    });
    emailSent = response.ok;
  } catch {
    emailSent = false;
  } finally {
    submitBtn.disabled = false;
    submitBtn.textContent = originalBtnText;
  }

  modalMessage.textContent = emailSent
    ? `Merci ${name} ! Votre commande de ${totalQty} × ${selectedVariety} (${formatFCFA(total)}) pour "${address}" a bien été envoyée. Vous pouvez aussi nous écrire sur WhatsApp ci-dessous.`
    : `Merci ${name} ! Votre commande de ${totalQty} × ${selectedVariety} (${formatFCFA(total)}) pour "${address}" est prête. Cliquez sur un des boutons WhatsApp ci-dessous pour l'envoyer directement.`;

  modalWhatsappLink.href = buildWhatsappUrl(WHATSAPP_NUMBER);
  modalWhatsappLink2.href = buildWhatsappUrl(WHATSAPP_NUMBER_2);
  confirmModal.hidden = false;
});

whatsappBtn.addEventListener("click", () => {
  if (!ensureAtLeastOneChicken()) return;
  window.open(buildWhatsappUrl(WHATSAPP_NUMBER), "_blank", "noopener,noreferrer");
});

whatsappBtn2.addEventListener("click", () => {
  if (!ensureAtLeastOneChicken()) return;
  window.open(buildWhatsappUrl(WHATSAPP_NUMBER_2), "_blank", "noopener,noreferrer");
});

closeModalBtn.addEventListener("click", () => {
  confirmModal.hidden = true;
});

confirmModal.addEventListener("click", (event) => {
  if (event.target === confirmModal) {
    confirmModal.hidden = true;
  }
});

updateSummary();
