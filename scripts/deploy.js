const hre = require("hardhat");

async function main() {
  // Deploy ProductRegistry
  console.log("Deploying ProductRegistry...");
  const ProductRegistry = await hre.ethers.getContractFactory("ProductRegistry");
  const productRegistry = await ProductRegistry.deploy();
  await productRegistry.deployed();
  console.log("ProductRegistry deployed to:", productRegistry.address);

  // Deploy OrderEscrow with ProductRegistry address
  console.log("Deploying OrderEscrow...");
  const OrderEscrow = await hre.ethers.getContractFactory("OrderEscrow");
  const orderEscrow = await OrderEscrow.deploy(productRegistry.address);
  await orderEscrow.deployed();
  console.log("OrderEscrow deployed to:", orderEscrow.address);

  // Set OrderEscrow as admin in ProductRegistry for permissioned updates
  console.log("Setting OrderEscrow as admin of ProductRegistry...");
  const txSetAdmin = await productRegistry.setAdmin(orderEscrow.address);
  await txSetAdmin.wait();
  console.log("OrderEscrow set as admin successfully");

  // Deploy ReviewSystem with OrderEscrow address
  console.log("Deploying ReviewSystem...");
  const ReviewSystem = await hre.ethers.getContractFactory("ReviewSystem");
  const reviewSystem = await ReviewSystem.deploy(orderEscrow.address);
  await reviewSystem.deployed();
  console.log("ReviewSystem deployed to:", reviewSystem.address);

  // Deploy RewardToken
  console.log("Deploying RewardToken...");
  const RewardToken = await hre.ethers.getContractFactory("RewardToken");
  const rewardToken = await RewardToken.deploy();
  await rewardToken.deployed();
  console.log("RewardToken deployed to:", rewardToken.address);

  // Optional: Return deployed addresses object for reference
  return {
    productRegistry: productRegistry.address,
    orderEscrow: orderEscrow.address,
    reviewSystem: reviewSystem.address,
    rewardToken: rewardToken.address,
  };
}

// Recommended pattern to catch errors for async scripts
main()
  .then((addresses) => {
    console.log("Deployment complete with addresses:", addresses);
    process.exit(0);
  })
  .catch((error) => {
    console.error("Deployment failed:", error);
    process.exit(1);
  });
