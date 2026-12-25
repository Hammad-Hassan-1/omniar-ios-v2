# OmniAR iPhone app (Ubuntu se, 0 PKR)

## A. IPA banayen (GitHub ka free Mac)
1. github.com par nayi PUBLIC repo `omniar-ios` banayen.
2. Is folder ke andar terminal:

       sudo apt install git gh usbmuxd
       gh auth login
       gh auth setup-git
       git init -b main
       git add .
       git commit -m "OmniAR app"
       git remote add origin https://github.com/YOUR_USERNAME/omniar-ios.git
       git push -u origin main

3. Repo > Actions > Build IPA. Green tick ke baad "OmniAR-ipa" download karen aur unzip karen.

## B. iPhone par install
1. iloader download karen: github.com/nab138/iloader (Releases, Linux wali file).
2. iPhone USB se lagayen, "Trust This Computer" dabayen.
3. iloader mein Apple ID se login karen, phir "Import IPA" se OmniAR.ipa chunen.
4. iPhone: Settings > Privacy & Security > Developer Mode on karen (restart hoga).
5. Settings > General > VPN & Device Management > apni Apple ID > Trust.

Free Apple ID wali app 7 din baad band hoti hai. Dobara iloader se install kar den.

## C. Realistic models
1. mint.gg/free-3d-food-models se model kholen (CC0, free) aur USDZ format export karen.
2. File ke naam rakhen: burger.usdz, pizza.usdz, fries.usdz, drink.usdz
3. Sources/ mein daalen (purana burger.usdz replace ho jayega), phir:

       git add . && git commit -m "new models" && git push

4. Nayi IPA download karke iloader se install karen.

Width App.swift ki `known` list mein set hoti hai. Koi aur naam (maslan apna scan) apni asli size par dikhta hai.
