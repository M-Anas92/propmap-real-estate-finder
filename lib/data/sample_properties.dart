import '../models/property_model.dart';
import 'app_images.dart';

/// The 12 starter listings.
///
/// The app itself loads listings from Firestore. This list is the source
/// that `tool/seed_firestore.js` uploads to the `properties` collection, and
/// the automated tests use it as their in-memory database.
///
/// Prices are realistic estimates for 2025-26 and are for demonstration only.
/// Owner names and phone numbers are fictional sample data.
const List<Property> sampleProperties = [
  Property(
    id: 'p1',
    title: 'Modern Family Villa',
    city: 'Lahore',
    location: 'DHA Phase 6',
    price: 45000000,
    propertyType: PropertyType.house,
    purpose: PropertyPurpose.buy,
    bedrooms: 5,
    bathrooms: 6,
    area: '10 Marla',
    description:
        'A thoughtfully designed 10 Marla villa in DHA Phase 6. Enjoy five '
        'spacious bedrooms, six bathrooms and sunlit living spaces, with a '
        'private lawn and covered parking. Close to schools, parks and '
        'everyday essentials.',
    images: [
      AppImages.villaDhaExterior,
      AppImages.livingRoomClassic,
      AppImages.kitchenModern,
      AppImages.bedroomWarm,
    ],
    features: [
      'Private lawn',
      'Covered parking',
      'Modern kitchen',
      'Servant quarter',
      '24/7 security',
      'Near park & school',
    ],
    ownerName: 'Ahmed Raza',
    ownerPhone: '+92 300 1112233',
    listedDaysAgo: 2,
  ),
  Property(
    id: 'p2',
    title: 'Hillside Luxury Apartment',
    city: 'Islamabad',
    location: 'E-11/2',
    price: 32500000,
    propertyType: PropertyType.apartment,
    purpose: PropertyPurpose.buy,
    bedrooms: 3,
    bathrooms: 3,
    area: '2,100 sq ft',
    description:
        'A bright corner apartment with floor-to-ceiling windows and open '
        'views of the Margalla Hills. Includes an open-plan lounge, a fitted '
        'kitchen and a large balcony, in a secure building with a lift and '
        'backup power.',
    images: [
      AppImages.apartmentTower,
      AppImages.livingRoomHills,
      AppImages.bedroomModern,
    ],
    features: [
      'Margalla Hills view',
      'Balcony',
      'Lift',
      'Power backup',
      'Reserved parking',
    ],
    ownerName: 'Sana Malik',
    ownerPhone: '+92 301 2223344',
    listedDaysAgo: 5,
  ),
  Property(
    id: 'p3',
    title: 'Contemporary Corner House',
    city: 'Islamabad',
    location: 'Bahria Enclave',
    price: 38000000,
    propertyType: PropertyType.house,
    purpose: PropertyPurpose.buy,
    bedrooms: 4,
    bathrooms: 5,
    area: '12 Marla',
    description:
        'A corner house with a modern facade, wide driveway and a landscaped '
        'front garden. The ground floor has a double-height lounge, while the '
        'upper floor offers four bedrooms with attached baths.',
    images: [
      AppImages.villaModernExterior,
      AppImages.livingRoomClassic,
      AppImages.kitchenModern,
    ],
    features: [
      'Corner plot',
      'Front garden',
      'Double-height lounge',
      'Solar panels',
      'Gated community',
    ],
    ownerName: 'Bilal Hussain',
    ownerPhone: '+92 302 3334455',
    listedDaysAgo: 1,
  ),
  Property(
    id: 'p4',
    title: 'Furnished Family Home',
    city: 'Lahore',
    location: 'Bahria Town, Sector C',
    price: 150000,
    propertyType: PropertyType.house,
    purpose: PropertyPurpose.rent,
    bedrooms: 4,
    bathrooms: 4,
    area: '10 Marla',
    description:
        'A fully furnished family home available for rent. Comes with air '
        'conditioners, a modern kitchen and a small lawn. Walking distance to '
        'the commercial area and the Grand Jamia Mosque.',
    images: [
      AppImages.livingRoomClassic,
      AppImages.bedroomWarm,
      AppImages.kitchenModern,
      AppImages.villaDhaExterior,
    ],
    features: [
      'Fully furnished',
      'Air conditioned',
      'Small lawn',
      'Car porch',
      'Near commercial area',
    ],
    ownerName: 'Ayesha Siddiqui',
    ownerPhone: '+92 303 4445566',
    listedDaysAgo: 3,
  ),
  Property(
    id: 'p5',
    title: 'Sea-Breeze Apartment',
    city: 'Karachi',
    location: 'Clifton Block 2',
    price: 120000,
    propertyType: PropertyType.apartment,
    purpose: PropertyPurpose.rent,
    bedrooms: 3,
    bathrooms: 3,
    area: '1,800 sq ft',
    description:
        'A well-kept apartment in Clifton, minutes from the sea front. Large '
        'windows bring in the sea breeze, and the building offers a lift, '
        'standby generator and round-the-clock security.',
    images: [
      AppImages.apartmentBlock,
      AppImages.livingRoomHills,
      AppImages.bedroomModern,
    ],
    features: [
      'Near sea view',
      'Lift',
      'Standby generator',
      '24/7 security',
      'Covered parking',
    ],
    ownerName: 'Faisal Qureshi',
    ownerPhone: '+92 304 5556677',
    listedDaysAgo: 7,
  ),
  Property(
    id: 'p6',
    title: 'Elegant Bungalow',
    city: 'Karachi',
    location: 'DHA Phase 8',
    price: 95000000,
    propertyType: PropertyType.house,
    purpose: PropertyPurpose.buy,
    bedrooms: 6,
    bathrooms: 7,
    area: '1 Kanal',
    description:
        'A spacious one-kanal bungalow in a quiet street of DHA Phase 8. '
        'Features a formal drawing room, family lounge, home office and a '
        'large garden ideal for family gatherings.',
    images: [
      AppImages.houseTerracePool,
      AppImages.livingRoomHills,
      AppImages.kitchenModern,
      AppImages.bedroomWarm,
    ],
    features: [
      'Large garden',
      'Home office',
      'Basement',
      'Servant quarter',
      'Solar system',
      'Wide street',
    ],
    ownerName: 'Hina Shah',
    ownerPhone: '+92 305 6667788',
    listedDaysAgo: 4,
  ),
  Property(
    id: 'p7',
    title: 'Residential Plot',
    city: 'Rawalpindi',
    location: 'Bahria Town Phase 8',
    price: 12500000,
    propertyType: PropertyType.plot,
    purpose: PropertyPurpose.buy,
    bedrooms: 0,
    bathrooms: 0,
    area: '10 Marla',
    description:
        'A 10 Marla residential plot on a 40 ft road with possession and all '
        'utilities available. Ideal for building your own home in a developed '
        'neighbourhood near parks and the main boulevard.',
    images: [AppImages.plotOpenLand, AppImages.plotForSale],
    features: [
      'Possession available',
      'Electricity & gas',
      '40 ft road',
      'Near park',
      'Developed area',
    ],
    ownerName: 'Usman Tariq',
    ownerPhone: '+92 306 7778899',
    listedDaysAgo: 10,
  ),
  Property(
    id: 'p8',
    title: 'Cozy Starter Home',
    city: 'Rawalpindi',
    location: 'Gulraiz Housing Scheme',
    price: 16500000,
    propertyType: PropertyType.house,
    purpose: PropertyPurpose.buy,
    bedrooms: 3,
    bathrooms: 3,
    area: '5 Marla',
    description:
        'A practical 5 Marla double-storey house, perfect for a small family. '
        'Recently renovated with new tiles, kitchen cabinets and fresh paint. '
        'Close to the main road and public transport.',
    images: [
      AppImages.villaDhaExterior,
      AppImages.bedroomModern,
      AppImages.kitchenModern,
    ],
    features: [
      'Recently renovated',
      'Double storey',
      'Near main road',
      'Gas & electricity',
    ],
    ownerName: 'Kamran Javed',
    ownerPhone: '+92 307 8889900',
    listedDaysAgo: 0,
  ),
  Property(
    id: 'p9',
    title: 'City Centre Apartment',
    city: 'Faisalabad',
    location: 'Kohinoor City',
    price: 55000,
    propertyType: PropertyType.apartment,
    purpose: PropertyPurpose.rent,
    bedrooms: 2,
    bathrooms: 2,
    area: '1,150 sq ft',
    description:
        'A modern two-bedroom apartment near Kohinoor One Mall. Comes with a '
        'fitted kitchen and a lounge with plenty of natural light. Great for '
        'working professionals and small families.',
    images: [
      AppImages.kitchenModern,
      AppImages.livingRoomHills,
      AppImages.bedroomModern,
      AppImages.apartmentBlock,
    ],
    features: [
      'Near shopping mall',
      'Fitted kitchen',
      'Lift',
      'Security guard',
    ],
    ownerName: 'Nadia Iqbal',
    ownerPhone: '+92 308 9990011',
    listedDaysAgo: 6,
  ),
  Property(
    id: 'p10',
    title: 'Spacious Family House',
    city: 'Faisalabad',
    location: 'Canal Road, Eden Valley',
    price: 28000000,
    propertyType: PropertyType.house,
    purpose: PropertyPurpose.buy,
    bedrooms: 5,
    bathrooms: 5,
    area: '10 Marla',
    description:
        'A spacious house in Eden Valley with easy access to Canal Road. '
        'Offers five bedrooms, a family lounge, a drawing room and a terrace '
        'with a view of the green belt.',
    images: [
      AppImages.villaModernExterior,
      AppImages.bedroomWarm,
      AppImages.livingRoomClassic,
    ],
    features: [
      'Terrace',
      'Drawing room',
      'Near Canal Road',
      'Gated society',
      'Car porch',
    ],
    ownerName: 'Zubair Ahmad',
    ownerPhone: '+92 309 1231234',
    listedDaysAgo: 2,
  ),
  Property(
    id: 'p11',
    title: 'Commercial-Area Plot',
    city: 'Lahore',
    location: 'DHA Phase 9 Prism',
    price: 21000000,
    propertyType: PropertyType.plot,
    purpose: PropertyPurpose.buy,
    bedrooms: 0,
    bathrooms: 0,
    area: '1 Kanal',
    description:
        'A one-kanal residential plot in DHA Phase 9 Prism, close to the '
        'commercial zone and Ring Road. A strong option for building a family '
        'home or long-term investment.',
    images: [AppImages.plotForSale, AppImages.plotOpenLand],
    features: [
      'Near Ring Road',
      'Close to commercial zone',
      'Corner option',
      'All dues clear',
    ],
    ownerName: 'Rabia Noor',
    ownerPhone: '+92 310 2342345',
    listedDaysAgo: 12,
  ),
  Property(
    id: 'p12',
    title: 'Executive Penthouse',
    city: 'Islamabad',
    location: 'Gulberg Greens',
    price: 250000,
    propertyType: PropertyType.apartment,
    purpose: PropertyPurpose.rent,
    bedrooms: 4,
    bathrooms: 4,
    area: '3,200 sq ft',
    description:
        'A top-floor penthouse with a private terrace and panoramic city and '
        'hill views. Ideal for executives and diplomats looking for a quiet, '
        'secure and fully serviced home.',
    images: [
      AppImages.livingRoomHills,
      AppImages.bedroomModern,
      AppImages.apartmentTower,
    ],
    features: [
      'Private terrace',
      'Panoramic view',
      'Gym access',
      'Concierge',
      'Two parking spaces',
    ],
    ownerName: 'Omar Farooq',
    ownerPhone: '+92 311 3453456',
    listedDaysAgo: 1,
  ),
  // Commercial listings (Search → Property type → Commercial).
  // Photos reuse the project's existing building images.
  Property(
    id: 'p13',
    title: 'Blue Area Office Floor',
    city: 'Islamabad',
    location: 'Blue Area',
    price: 450000,
    propertyType: PropertyType.commercial,
    purpose: PropertyPurpose.rent,
    bedrooms: 0,
    bathrooms: 2,
    area: '4,000 sq ft',
    description:
        'A full open-plan office floor on Jinnah Avenue in Blue Area, the '
        'business centre of Islamabad. Ready for a corporate office, with '
        'lift access, backup power and reserved parking.',
    images: [AppImages.apartmentTower, AppImages.apartmentBlock],
    features: [
      'Lift access',
      'Power backup',
      'Reserved parking',
      'Security staff',
      'Central air conditioning',
    ],
    ownerName: 'Hamza Qureshi',
    ownerPhone: '+92 312 4564567',
    listedDaysAgo: 3,
  ),
  Property(
    id: 'p14',
    title: 'D Ground Commercial Building',
    city: 'Faisalabad',
    location: 'D Ground, People\'s Colony',
    price: 95000000,
    propertyType: PropertyType.commercial,
    purpose: PropertyPurpose.buy,
    bedrooms: 0,
    bathrooms: 4,
    area: '8 Marla',
    description:
        'A four-storey commercial building in the busy D Ground market. '
        'Ground-floor shops with offices above, currently rented, making it a '
        'ready income-generating investment.',
    images: [AppImages.apartmentBlock, AppImages.apartmentTower],
    features: [
      'Main road frontage',
      'Shopping area',
      'Rented shops',
      'Generator',
      'Parking',
    ],
    ownerName: 'Shazia Malik',
    ownerPhone: '+92 313 5675678',
    listedDaysAgo: 6,
  ),
];
