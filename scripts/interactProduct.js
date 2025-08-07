require("dotenv").config();
const { ethers } = require("hardhat");

async function main() {
  // Replace this with your deployed ProductRegistry contract address
  const productRegistryAddress = process.env.PRODUCT_REGISTRY_ADDRESS;

  // Get the contract factory & attached contract instance
  const ProductRegistry = await ethers.getContractFactory("ProductRegistry");
  const productRegistry = ProductRegistry.attach(productRegistryAddress);

  // Get signer (deployer or test wallet from Hardhat config or .env)
  const [signer] = await ethers.getSigners();
  console.log("Using signer:", signer.address);

  // --- Register a new product ---
  console.log("Registering a new product...");

  const name = "Sample Product";
  const description = "This is a test product for the blockchain store";
  const imageHash = "QmExampleIpfsHashForImage";         // Replace with real IPFS hash, e.g. from Pinata
  const provenanceHash = "QmExampleIpfsHashForProvenance"; // Provenance metadata IPFS hash
  const priceWei = ethers.utils.parseEther("0.05");       // Price: 0.05 ETH

  const tx = await productRegistry.registerProduct(
    name,
    description,
    imageHash,
    provenanceHash,
    priceWei
  );

  console.log("Transaction sent. Waiting for confirmation...");
  const receipt = await tx.wait();

  // Extract productId from emitted event ProductRegistered
  const event = receipt.events.find((e) => e.event === "ProductRegistered");
  const productId = event.args.productId.toString();

  console.log(`Product successfully registered with ID: ${productId}`);

  // --- Fetch product details by ID ---
  console.log(`Fetching details of product ID ${productId}...`);
  const product = await productRegistry.getProduct(productId);

  console.log("Product Details:");
  console.log(`ID: ${product.id}`);
  console.log(`Owner: ${product.owner}`);
  console.log(`Name: ${product.name}`);
  console.log(`Description: ${product.description}`);
  console.log(`Image IPFS Hash: ${product.imageHash}`);
  console.log(`Provenance IPFS Hash: ${product.provenanceHash}`);
  console.log(`Price (Wei): ${product.priceWei.toString()}`);
  console.log(`For Sale: ${product.forSale}`);
  console.log(`Timestamp: ${new Date(product.timestamp.toNumber() * 1000).toLocaleString()}`);

  // --- Fetch all products for this vendor ---
  console.log(`Fetching all products listed by the vendor ${signer.address}...`);
  const vendorProductIds = await productRegistry.getProductsByVendor(signer.address);

  console.log("Product IDs listed by vendor:", vendorProductIds.map(id => id.toString()));

  // Optionally: Update an existing product (uncomment and fill details if needed)
  /*
  console.log(`Updating product ID ${productId}...`);
  const updateTx = await productRegistry.updateProduct(
    productId,
    "Updated Product Name",
    "",                  // empty string to keep old description
    "",                  // empty string to keep old imageHash
    "",                  // empty string to keep old provenanceHash
    ethers.utils.parseEther("0.06"),  // new price 0.06 ETH
    true                 // keep forSale true
  );
  await updateTx.wait();
  console.log("Product updated successfully.");
  */
}

main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("Error in interactProduct.js:", error);
    process.exit(1);
  });
