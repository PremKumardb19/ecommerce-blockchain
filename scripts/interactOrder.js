require("dotenv").config();
const { ethers } = require("hardhat");

async function main() {
  const orderEscrowAddress = process.env.ORDER_ESCROW_ADDRESS; // Replace with deployed address
  const productRegistryAddress = process.env.PRODUCT_REGISTRY_ADDRESS; // (Optional if needed for extra calls)

  // Attach to deployed OrderEscrow contract
  const OrderEscrow = await ethers.getContractFactory("OrderEscrow");
  const orderEscrow = OrderEscrow.attach(orderEscrowAddress);

  // Get signer
  const [buyer] = await ethers.getSigners();
  console.log("Using buyer address:", buyer.address);

  // --- Place an order ---
  const productId = 1; // Replace with actual productId to purchase
  const productPrice = ethers.utils.parseEther("0.05"); 

  // Call placeOrder (ensure your account has enough ETH for payment + gas)
  console.log(`Placing order for product ID ${productId} with price ${productPrice.toString()} wei...`);
  const txPlaceOrder = await orderEscrow.placeOrder(productId, { value: productPrice });
  const receipt = await txPlaceOrder.wait();

  // Extract orderId from emitted event
  const orderPlacedEvent = receipt.events.find(event => event.event === "OrderPlaced");
  const orderId = orderPlacedEvent.args.orderId.toString();
  console.log(`Order placed successfully! Order ID: ${orderId}`);

  // --- Confirm delivery (buyer action) ---
  // Uncomment below to confirm delivery after receiving the product
  /*
  console.log(`Confirming delivery for order ID ${orderId}...`);
  const txConfirm = await orderEscrow.confirmDelivery(orderId);
  await txConfirm.wait();
  console.log("Delivery confirmed, funds released to seller.");
  */

  // --- Open dispute (optional) ---
  /*
  console.log(`Opening dispute for order ID ${orderId}...`);
  const txDispute = await orderEscrow.openDispute(orderId);
  await txDispute.wait();
  console.log("Dispute opened for the order.");
  */

  // --- Resolve dispute (admin function, demo only: refund or release) ---
  /*
  const resolveAsRefund = true; // true to refund buyer, false to release to seller
  console.log(`Resolving dispute for order ${orderId} with refundBuyer=${resolveAsRefund}...`);
  const txResolve = await orderEscrow.resolveDispute(orderId, resolveAsRefund);
  await txResolve.wait();
  console.log("Dispute resolved.");
  */

  // --- Fetch order details ---
  const order = await orderEscrow.getOrder(orderId);
  console.log("Order details:", {
    orderId: order.id.toString(),
    productId: order.productId.toString(),
    buyer: order.buyer,
    seller: order.seller,
    value: order.value.toString(),
    status: order.status.toString(),
    timestamp: new Date(order.timestamp.toNumber() * 1000).toLocaleString(),
  });
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("Error in interactOrder.js:", error);
    process.exit(1);
  });
