// the road is 'roygbv' infinitely. the instructions is the data we were given
// using that data compute the distance travelled.

#include <cstddef>
#include <string>
#include <iostream>
#include <fstream>
#include <sstream>
#include <vector>
#include <unordered_map>

int distanceCalc(const std::string& data, const std::unordered_map<char, int>& road);

int main(){
    // reading the file in
    std::ifstream file("data/day2data.txt");
    // verifying the file opened
    if(!file.is_open()){
        std::cerr << "error cannot open file\n";
        return 1;
    }

    // reading entire file buffer into a string stream
    std::stringstream buffer;
    buffer << file.rdbuf();

    // saving buffer as a string
    std::string data = buffer.str();
    file.close();

    // file is read stored and outputted properly
    //std::cout << data << std::endl;

        //------------solving part 1 begins here------------//


    std::unordered_map<char,int> road = {{'r', 0},
                                        {'o', 1},
                                        {'y', 2},
                                        {'g', 3},
                                        {'b', 4},
                                        {'v', 5}};



    distanceCalc(data, road);



        //------------solving part 2 begins here------------//




    return 0;

}

int distanceCalc(const std::string& data, const std::unordered_map<char, int>& road){
    int position = 0;
    int totalDis = 0;
    int count = 0;

    for(auto i = 0; i < data.size(); i++){
        char c = data[i]; // saves the letter at postion i
        if(road.count(c) == 0) continue; // so we stop at '\n'

        int target = road.at(c); // outputs the number associated with the letter in the map
                             // if c in data = r, target = 0 in unordered map basically translating char to int

        if( target > position){
            count = target -  position;
            totalDis += count;
        } else if (target < position){
            count = (target + 6) - position;
            totalDis += count;
        } else {
            totalDis += 6;
        }
        position = target;
    }

    std::cout << "Total Distance Traveled: " << totalDis;
    return totalDis;

}
