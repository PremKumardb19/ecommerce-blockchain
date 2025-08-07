require("dotenv").config();
const { ethers } = require("hardhat");

async function main() {
  const rewardTokenAddress = process.env.REWARD_TOKEN_ADDRESS; // Replace with deployed RewardToken address

  // Attach to RewardToken contract
  const RewardToken = await ethers.getContractFactory("RewardToken");
  const rewardToken = RewardToken.attach(rewardTokenAddress);

  // Get signer for minting (should be owner)
  const [owner, user] = await ethers.getSigners();
  console.log("Using owner address for minting:", owner.address);
  console.log("User address for balance check:", user.address);

  // --- Mint tokens to user ---
  const mintAmount = ethers.utils.parseUnits("100", 18); // Mint 100 tokens (assuming 18 decimals)

  try {
    console.log(`Minting ${ethers.utils.formatUnits(mintAmount, 18)} tokens to ${user.address}...`);
    const txMint = await rewardToken.mint(user.address, mintAmount);
    await txMint.wait();
    console.log("Mint successful.");
  } catch (err) {
    console.error("Mint failed. Are you the owner?", err);
  }

  // --- Check token balance of user ---
  const balance = await rewardToken.balanceOf(user.address);
  console.log(`User token balance: ${ethers.utils.formatUnits(balance, 18)} ECRT`);

  // --- Burn tokens from user (optional) ---
  /*
  console.log("Burning 10 tokens from user...");
  const userSigner = rewardToken.connect(user);
  const burnAmount = ethers.utils.parseUnits("10", 18);
  const txBurn = await userSigner.burn(burnAmount);
  await txBurn.wait();
  console.log("Burn complete.");
  */
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("Error in interactReward.js:", error);
    process.exit(1);
  });
