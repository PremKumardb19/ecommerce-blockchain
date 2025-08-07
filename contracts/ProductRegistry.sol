// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title Product Registry for Blockchain E-Commerce
/// @author PremKumar B
/// @notice Store, update, and fetch product data for e-commerce dApps, linking to IPFS for media and provenance info
/// @dev Added admin role for marketplace or escrow control over sale status

contract ProductRegistry {
    /// @notice Struct to represent a product
    struct Product {
        uint256 id;                // Unique product ID (autoincremented)
        address owner;             // Vendor address
        string name;               // Product name/title
        string description;        // Product short description
        string imageHash;          // IPFS hash (e.g., Qm... from Pinata) for product image/media
        string provenanceHash;     // IPFS hash for proof of origin/certificate/etc.
        uint256 priceWei;          // Price in wei (smallest ETH unit)
        bool forSale;              // Sale status
        uint256 timestamp;         // Last updated (block timestamp)
    }

    // State variables
    uint256 public productCount;
    mapping(uint256 => Product) private products;                 // productId => Product
    mapping(address => uint256[]) private vendorProducts;         // vendor => productIds

    address public owner;      // contract owner (deployer)
    address public admin;      // privileged admin (marketplace, escrow)

    // --- Events ---
    event ProductRegistered(
        uint256 indexed productId,
        address indexed owner,
        string name,
        uint256 priceWei
    );
    event ProductUpdated(
        uint256 indexed productId,
        string name,
        uint256 priceWei,
        bool forSale
    );
    event OwnershipTransferred(
        uint256 indexed productId,
        address indexed from,
        address indexed to
    );
    event AdminChanged(address indexed previousAdmin, address indexed newAdmin);

    // --- Modifiers ---
    modifier onlyOwner() {
        require(msg.sender == owner, "only owner");
        _;
    }

    modifier onlyOwnerOrAdmin(uint256 productId) {
        Product memory p = products[productId];
        require(p.id != 0, "not found");
        require(msg.sender == p.owner || msg.sender == admin, "only owner or admin");
        _;
    }

    // --- Constructor ---
    constructor() {
        owner = msg.sender;
        admin = msg.sender;  // initialize admin to deployer or set after
    }

    // --- Admin management ---
    function setAdmin(address newAdmin) external onlyOwner {
        require(newAdmin != address(0), "zero address");
        emit AdminChanged(admin, newAdmin);
        admin = newAdmin;
    }

    // --- Core Functions ---

    /// @notice Register a new product
    /// @param name Product title
    /// @param description Product short description
    /// @param imageHash IPFS hash for image/media
    /// @param provenanceHash IPFS hash for authenticity/supply proof
    /// @param priceWei Price in wei
    /// @return productId Autoincremented ID
    function registerProduct(
        string calldata name,
        string calldata description,
        string calldata imageHash,
        string calldata provenanceHash,
        uint256 priceWei
    ) external returns (uint256 productId) {
        require(bytes(name).length > 0, "missing name");
        require(bytes(imageHash).length > 0, "missing image hash");
        require(priceWei > 0, "price must be > 0");

        productCount += 1;
        productId = productCount;

        products[productId] = Product({
            id: productId,
            owner: msg.sender,
            name: name,
            description: description,
            imageHash: imageHash,
            provenanceHash: provenanceHash,
            priceWei: priceWei,
            forSale: true,
            timestamp: block.timestamp
        });

        vendorProducts[msg.sender].push(productId);

        emit ProductRegistered(productId, msg.sender, name, priceWei);
    }

    /// @notice Update metadata & sale status (only owner or admin)
    /// @param productId Product id
    /// @param name New name (empty for no change)
    /// @param description New desc (empty for none)
    /// @param imageHash New image hash (empty for none)
    /// @param provenanceHash New provenance (empty for none)
    /// @param priceWei New price (0 for no change)
    /// @param forSale New sale status
    function updateProduct(
        uint256 productId,
        string calldata name,
        string calldata description,
        string calldata imageHash,
        string calldata provenanceHash,
        uint256 priceWei,
        bool forSale
    ) external onlyOwnerOrAdmin(productId) {
        Product storage p = products[productId];

        if (bytes(name).length > 0) p.name = name;
        if (bytes(description).length > 0) p.description = description;
        if (bytes(imageHash).length > 0) p.imageHash = imageHash;
        if (bytes(provenanceHash).length > 0) p.provenanceHash = provenanceHash;
        if (priceWei > 0) p.priceWei = priceWei;

        p.forSale = forSale;
        p.timestamp = block.timestamp;

        emit ProductUpdated(productId, p.name, p.priceWei, forSale);
    }

    /// @notice Only admin can mark product sale status (useful for escrow contracts)
    /// @param productId Product id
    /// @param forSale New sale status
    function markProductSaleStatus(uint256 productId, bool forSale) external {
        require(msg.sender == admin, "only admin");
        Product storage p = products[productId];
        require(p.id != 0, "not found");
        if (p.forSale != forSale) {
            p.forSale = forSale;
            p.timestamp = block.timestamp;
            emit ProductUpdated(productId, p.name, p.priceWei, forSale);
        }
    }

    /// @notice Fetch product details
    function getProduct(uint256 productId)
        external
        view
        returns (Product memory)
    {
        Product memory product = products[productId];
        require(product.id != 0, "not found");
        return product;
    }

    /// @notice Get all product IDs listed by vendor
    function getProductsByVendor(address vendor)
        external
        view
        returns (uint256[] memory)
    {
        return vendorProducts[vendor];
    }

    /// @notice Transfer ownership (e.g., after purchase; callable by seller or marketplace/admin)
    function transferProductOwnership(uint256 productId, address newOwner) external {
        Product storage p = products[productId];
        require(p.id != 0, "not found");
        require(msg.sender == p.owner || msg.sender == admin, "only owner or admin");
        require(newOwner != address(0) && newOwner != p.owner, "bad address");
        address oldOwner = p.owner;
        p.owner = newOwner;
        p.timestamp = block.timestamp;
        vendorProducts[newOwner].push(productId);
        // TODO: optionally remove productId from old owner's list
        emit OwnershipTransferred(productId, oldOwner, newOwner);
    }

    /// @notice For UI: Get all available (for sale) products (inefficient on-chain, best use event logs off-chain)
    function getAllForSaleProductIds() external view returns (uint256[] memory) {
        uint256[] memory tmp = new uint256[](productCount);
        uint256 counter = 0;
        for (uint256 i = 1; i <= productCount; i++) {
            if (products[i].forSale) {
                tmp[counter] = i;
                counter++;
            }
        }
        uint256[] memory result = new uint256[](counter);
        for (uint256 j = 0; j < counter; j++) {
            result[j] = tmp[j];
        }
        return result;
    }
}
