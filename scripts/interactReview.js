require("dotenv").config();
const { ethers } = require("hardhat");

async function main() {
  const reviewSystemAddress = process.env.REVIEW_SYSTEM_ADDRESS // Replace with your deployed ReviewSystem address
  const orderEscrowAddress = process.env.ORDER_ESCROW_ADDRESS;   // Needed if you want to check purchase state off-chain

  // Attach to ReviewSystem contract
  const ReviewSystem = await ethers.getContractFactory("ReviewSystem");
  const reviewSystem = ReviewSystem.attach(reviewSystemAddress);

  // Signer (buyer)
  const [reviewer] = await ethers.getSigners();
  console.log("Using reviewer address:", reviewer.address);

  const productId = 1;  // Product to review
  const rating = 5;     // Rating 1-5
  const reviewText = "Excellent product, fast shipping!";

  // Add review (only if reviewer has purchased the product)
  try {
    const txAddReview = await reviewSystem.addReview(productId, rating, reviewText);
    await txAddReview.wait();
    console.log(`Review added successfully for product ID ${productId}`);
  } catch (err) {
    console.error("Error adding review. Make sure you are a verified buyer and haven't reviewed yet.", err);
  }

  // Fetch reviews for a product
  console.log(`Fetching all reviews for product ID ${productId}...`);
  const reviews = await reviewSystem.getReviews(productId);

  for (let i = 0; i < reviews.length; i++) {
    const r = reviews[i];
    console.log(`Review #${i + 1} - Reviewer: ${r.reviewer}, Rating: ${r.rating.toString()}, Text: ${r.reviewText}, Timestamp: ${new Date(r.timestamp.toNumber() * 1000).toLocaleString()}`);
  }
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("Error in interactReview.js:", error);
    process.exit(1);
  });
